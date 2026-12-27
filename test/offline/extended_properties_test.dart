import 'dart:typed_data';

import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ServiceObjectPropertyException.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/Uuid.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

const _setId = 'c11e10df-f412-42db-8f29-d39316a05940';

void main() {
  final category = ExtendedPropertyDefinition.withPropertySetIdAndName(
    Uuid(_setId),
    'Category',
    MapiPropertyType.StringArray,
  );
  final priority = ExtendedPropertyDefinition.withPropertySetIdAndId(
    Uuid(_setId),
    42,
    MapiPropertyType.Integer,
  );
  final service = ExchangeService.withVersion(ExchangeVersion.Exchange2013_SP1);

  test('the indexer reads assigned and missing properties on folders', () {
    final folder = Folder(service)..SetExtendedProperty(priority, 0);
    expect(folder[priority], 0);
    folder.RemoveExtendedProperty(priority);
    expect(
      () => folder[priority],
      throwsA(isA<ServiceObjectPropertyException>()),
    );
  });

  test('TryGetProperty supports extended and regular item properties', () {
    final message = EmailMessage(service)
      ..Subject = 'Plan'
      ..SetExtendedProperty(category, ['a', 'b']);
    final labels = OutParam<List<String>>();
    expect(message.TryGetPropertyGeneric(category, labels), isTrue);
    expect(labels.param, ['a', 'b']);
    final value = OutParam<Object>();
    expect(message.TryGetProperty(ItemSchema.Subject, value), isTrue);
    expect(value.param, 'Plan');
    expect(message.TryGetProperty(category, value), isTrue);
    expect(value.param, labels.param);
    expect(message.TryGetProperty(priority, value), isFalse);
    expect(value.param, isNull);
  });

  test('a rejected value leaves the collection and change log intact', () {
    final properties = ExtendedPropertyCollection();
    expect(
      () => properties.SetExtendedProperty(priority, 'invalid'),
      throwsA(isA<ArgumentException>()),
    );
    expect(properties, isEmpty);
    expect(properties.AddedItems, isEmpty);
    properties.SetExtendedProperty(priority, 42);
    properties.ClearChangeLog();
    expect(
      () => properties.SetExtendedProperty(priority, 'invalid'),
      throwsA(isA<ArgumentException>()),
    );
    expect(properties.single.Value, 42);
    expect(properties.ModifiedItems, isEmpty);
  });

  test('array equality preserves element boundaries and binary values', () {
    ExtendedProperty labels(List<String> value) =>
        ExtendedProperty.withDefinition(category)..Value = value;
    expect(labels(['a,b', 'c']), isNot(labels(['a', 'b,c'])));
    final data = ExtendedPropertyDefinition.withTag(
      0x1234,
      MapiPropertyType.BinaryArray,
    );
    ExtendedProperty bytes(int n) =>
        ExtendedProperty.withDefinition(data)
          ..Value = [
            Uint8List.fromList([n]),
          ];
    expect(bytes(1), bytes(1));
    expect(bytes(1).hashCode, bytes(1).hashCode);
    expect(bytes(1), isNot(bytes(2)));
  });

  test('GetItem sends plain GUIDs and matches the response regardless of GUID case', () async {
    final server = await FakeEwsServer.start();
    addTearDown(server.close);
    server.nextResponse = soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="message" ChangeKey="ck1"/>
          <t:ExtendedProperty>
            <t:ExtendedFieldURI PropertySetId="${_setId.toUpperCase()}" PropertyName="Category" PropertyType="StringArray"/>
            <t:Values><t:Value>Work, Europe</t:Value><t:Value>Sales</t:Value></t:Values>
          </t:ExtendedProperty>
          <t:ExtendedProperty>
            <t:ExtendedFieldURI PropertySetId="$_setId" PropertyId="42" PropertyType="Integer"/>
            <t:Value>7</t:Value>
          </t:ExtendedProperty>
        </t:Message>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''');
    final message = await EmailMessage.Bind(
      server.service(),
      ItemId.withUniqueId('message'),
      PropertySet.fromPropertyDefinitions([category, priority]),
    );
    final fields = elements(server.lastRequest, 'ExtendedFieldURI');
    expect(fields.map((e) => e.getAttribute('PropertySetId')), [
      _setId,
      _setId,
    ]);
    expect(fields.first.getAttribute('PropertyName'), 'Category');
    expect(fields.last.getAttribute('PropertyId'), '42');
    expect(message[category], ['Work, Europe', 'Sales']);
    expect(message[priority], 7);
    expect(message.GetLoadedPropertyDefinitions().toSet(), contains(category));
    expect(message.IsDirty, isFalse);
  });

  test(
    'removing and reassigning a saved property sends just one update',
    () async {
      final server = await FakeEwsServer.start();
      addTearDown(server.close);
      server.responses.addAll([
        soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items><t:Message><t:ItemId Id="message" ChangeKey="ck1"/></t:Message></m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>'''),
        soapEnvelope('''
<m:UpdateItemResponse>
  <m:ResponseMessages>
    <m:UpdateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items><t:Message><t:ItemId Id="message" ChangeKey="ck2"/></t:Message></m:Items>
      <m:ConflictResults><t:Count>0</t:Count></m:ConflictResults>
    </m:UpdateItemResponseMessage>
  </m:ResponseMessages>
</m:UpdateItemResponse>'''),
      ]);
      final message = EmailMessage(server.service())
        ..SetExtendedProperty(priority, 1);
      await message.Save();
      expect(message.RemoveExtendedProperty(priority), isTrue);
      message.SetExtendedProperty(priority, 2);
      await message.Update(ConflictResolutionMode.AlwaysOverwrite);
      final update = elements(server.lastRequest, 'Updates').single;
      expect(elements(update, 'DeleteItemField'), isEmpty);
      expect(elements(update, 'SetItemField'), hasLength(1));
      expect(elements(update, 'Value').single.innerText, '2');
      expect(message.IsDirty, isFalse);
    },
  );
}
