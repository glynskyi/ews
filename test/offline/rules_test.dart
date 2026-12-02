import 'package:ews/ComplexProperties/CreateRuleOperation.dart';
import 'package:ews/ComplexProperties/DeleteRuleOperation.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/Rule.dart';
import 'package:ews/ComplexProperties/RuleOperation.dart';
import 'package:ews/ComplexProperties/SetRuleOperation.dart';
import 'package:ews/Core/Requests/GetInboxRulesRequest.dart';
import 'package:ews/Core/Requests/UpdateInboxRulesRequest.dart';
import 'package:ews/Enumerations/FlaggedForAction.dart';
import 'package:ews/Enumerations/Importance.dart';
import 'package:ews/Enumerations/RuleErrorCode.dart';
import 'package:ews/Enumerations/RuleProperty.dart';
import 'package:ews/Enumerations/Sensitivity.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/Exceptions/UpdateInboxRulesException.dart';
import 'package:ews/misc/MobilePhone.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

// Shape documented for GetInboxRulesResponse: the response body uses the
// messages namespace as default namespace, rules use the types namespace.
final getInboxRulesResponse = soapEnvelope('''
<GetInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <OutlookRuleBlobExists>true</OutlookRuleBlobExists>
  <InboxRules>
    <Rule xmlns="$ewsTypesNs">
      <RuleId>AQAAAAAAAAE=</RuleId>
      <DisplayName>Project mail</DisplayName>
      <Priority>2</Priority>
      <IsEnabled>true</IsEnabled>
      <IsInError>false</IsInError>
      <Conditions>
        <ContainsSubjectStrings>
          <String>Project</String>
          <String>Status</String>
        </ContainsSubjectStrings>
        <FlaggedForAction>FollowUp</FlaggedForAction>
        <FromAddresses>
          <Address>
            <Name>Boss</Name>
            <EmailAddress>boss@contoso.com</EmailAddress>
            <RoutingType>SMTP</RoutingType>
          </Address>
        </FromAddresses>
        <HasAttachments>true</HasAttachments>
        <Importance>High</Importance>
        <IsNDR>true</IsNDR>
        <Sensitivity>Confidential</Sensitivity>
        <WithinDateRange>
          <StartDateTime>2024-01-01T00:00:00Z</StartDateTime>
          <EndDateTime>2024-12-31T00:00:00Z</EndDateTime>
        </WithinDateRange>
        <WithinSizeRange>
          <MinimumSize>10</MinimumSize>
          <MaximumSize>500</MaximumSize>
        </WithinSizeRange>
      </Conditions>
      <Exceptions>
        <ContainsBodyStrings>
          <String>Newsletter</String>
        </ContainsBodyStrings>
        <IsAutomaticReply>true</IsAutomaticReply>
      </Exceptions>
      <Actions>
        <AssignCategories>
          <String>Work</String>
        </AssignCategories>
        <MoveToFolder>
          <FolderId Id="AAMkFolderId=" ChangeKey="AQAAAA=="/>
        </MoveToFolder>
        <ForwardToRecipients>
          <Address>
            <Name>Assistant</Name>
            <EmailAddress>assistant@contoso.com</EmailAddress>
            <RoutingType>SMTP</RoutingType>
          </Address>
        </ForwardToRecipients>
        <MarkImportance>Low</MarkImportance>
        <SendSMSAlertToRecipients>
          <Address>
            <Name>Phone</Name>
            <EmailAddress>+15551234567</EmailAddress>
            <RoutingType>MOBILE</RoutingType>
          </Address>
        </SendSMSAlertToRecipients>
        <ServerReplyWithMessage Id="AAMkReplyTemplate=" ChangeKey="CQAAAA=="/>
        <StopProcessingRules>true</StopProcessingRules>
      </Actions>
    </Rule>
    <Rule xmlns="$ewsTypesNs">
      <RuleId>AQAAAAAAAAI=</RuleId>
      <DisplayName>Legacy rule</DisplayName>
      <Priority>3</Priority>
      <IsEnabled>false</IsEnabled>
      <IsNotSupported>true</IsNotSupported>
      <Conditions/>
      <Exceptions/>
      <Actions>
        <Delete>true</Delete>
      </Actions>
    </Rule>
  </InboxRules>
</GetInboxRulesResponse>''');

// No rules: InboxRules is absent and OutlookRuleBlobExists is false.
final getInboxRulesEmptyResponse = soapEnvelope('''
<GetInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <OutlookRuleBlobExists>false</OutlookRuleBlobExists>
</GetInboxRulesResponse>''');

// A rule using CopyToFolder, PermanentDelete, Redirect and forwarding as
// attachment.
final getInboxRulesCopyResponse = soapEnvelope('''
<GetInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <OutlookRuleBlobExists>false</OutlookRuleBlobExists>
  <InboxRules>
    <Rule xmlns="$ewsTypesNs">
      <RuleId>AQAAAAAAAAM=</RuleId>
      <DisplayName>Copy and redirect</DisplayName>
      <Priority>1</Priority>
      <IsEnabled>true</IsEnabled>
      <IsInError>true</IsInError>
      <Conditions>
        <SentToAddresses>
          <Address>
            <EmailAddress>team@contoso.com</EmailAddress>
            <RoutingType>SMTP</RoutingType>
          </Address>
        </SentToAddresses>
        <SentOnlyToMe>true</SentOnlyToMe>
        <ItemClasses>
          <String>IPM.Note</String>
        </ItemClasses>
      </Conditions>
      <Exceptions/>
      <Actions>
        <CopyToFolder>
          <FolderId Id="AAMkCopyFolder=" ChangeKey="AQAAAB=="/>
        </CopyToFolder>
        <ForwardAsAttachmentToRecipients>
          <Address>
            <EmailAddress>archive@contoso.com</EmailAddress>
            <RoutingType>SMTP</RoutingType>
          </Address>
        </ForwardAsAttachmentToRecipients>
        <PermanentDelete>true</PermanentDelete>
        <RedirectToRecipients>
          <Address>
            <EmailAddress>other@contoso.com</EmailAddress>
            <RoutingType>SMTP</RoutingType>
          </Address>
        </RedirectToRecipients>
      </Actions>
    </Rule>
  </InboxRules>
</GetInboxRulesResponse>''');

final updateInboxRulesSuccess = soapEnvelope('''
<UpdateInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
</UpdateInboxRulesResponse>''');

final updateInboxRulesError = soapEnvelope('''
<UpdateInboxRulesResponse ResponseClass="Error" xmlns="$ewsMessagesNs">
  <MessageText>Validation error occurred while processing inbox rules.</MessageText>
  <ResponseCode>ErrorInboxRulesValidationError</ResponseCode>
  <DescriptiveLinkKey>0</DescriptiveLinkKey>
  <RuleOperationErrors>
    <RuleOperationError xmlns="$ewsTypesNs">
      <OperationIndex>1</OperationIndex>
      <ValidationErrors>
        <Error>
          <FieldURI>Action:MoveToFolder</FieldURI>
          <ErrorCode>InvalidFolderId</ErrorCode>
          <ErrorMessage>The folder ID is invalid.</ErrorMessage>
          <FieldValue>AAMkBadFolder=</FieldValue>
        </Error>
        <Error>
          <FieldURI>DisplayName</FieldURI>
          <ErrorCode>EmptyValueFound</ErrorCode>
          <ErrorMessage>A value is required.</ErrorMessage>
          <FieldValue/>
        </Error>
      </ValidationErrors>
    </RuleOperationError>
  </RuleOperationErrors>
</UpdateInboxRulesResponse>''');

xml.XmlElement single(xml.XmlNode node, String localName) {
  final found = elements(node, localName).toList();
  expect(found, hasLength(1), reason: 'expected exactly one <$localName>');
  return found.single;
}

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() async {
    await server.close();
  });

  group('GetInboxRules', () {
    test(
      'writes request and parses rules with conditions/actions/exceptions',
      () async {
        server.nextResponse = getInboxRulesResponse;
        final request = GetInboxRulesRequest(server.service())
          ..MailboxSmtpAddress = 'user@contoso.com';

        final response = await request.Execute();

        // Request XML.
        final body = single(server.lastRequest, 'GetInboxRules');
        expect(body.namespaceUri, ewsMessagesNs);
        final mailbox = single(body, 'MailboxSmtpAddress');
        expect(mailbox.namespaceUri, ewsMessagesNs);
        expect(mailbox.innerText, 'user@contoso.com');

        // Parsed response.
        expect(response.Result, ServiceResult.Success);
        final rules = response.Rules;
        expect(rules.OutlookRuleBlobExists, isTrue);
        expect(rules.Count, 2);

        final rule = rules[0];
        expect(rule.Id, 'AQAAAAAAAAE=');
        expect(rule.DisplayName, 'Project mail');
        expect(rule.Priority, 2);
        expect(rule.IsEnabled, isTrue);
        expect(rule.IsInError, isFalse);
        expect(rule.IsNotSupported, isFalse);

        final c = rule.Conditions;
        expect(c.ContainsSubjectStrings.toList(), ['Project', 'Status']);
        expect(c.FlaggedForAction, FlaggedForAction.FollowUp);
        expect(c.FromAddresses.Count, 1);
        expect(c.FromAddresses[0].Name, 'Boss');
        expect(c.FromAddresses[0].Address, 'boss@contoso.com');
        expect(c.HasAttachments, isTrue);
        expect(c.Importance, Importance.High);
        expect(c.IsNonDeliveryReport, isTrue);
        expect(c.Sensitivity, Sensitivity.Confidential);
        expect(c.WithinDateRange.Start, DateTime.utc(2024, 1, 1));
        expect(c.WithinDateRange.End, DateTime.utc(2024, 12, 31));
        expect(c.WithinSizeRange.MinimumSize, 10);
        expect(c.WithinSizeRange.MaximumSize, 500);
        expect(c.IsAutomaticReply, isFalse);

        final e = rule.Exceptions;
        expect(e.ContainsBodyStrings.toList(), ['Newsletter']);
        expect(e.IsAutomaticReply, isTrue);
        expect(e.ContainsSubjectStrings.Count, 0);

        final a = rule.Actions;
        expect(a.AssignCategories.toList(), ['Work']);
        expect(a.MoveToFolder, isNotNull);
        expect(a.MoveToFolder!.UniqueId, 'AAMkFolderId=');
        expect(a.CopyToFolder, isNull);
        expect(a.ForwardToRecipients.Count, 1);
        expect(a.ForwardToRecipients[0].Address, 'assistant@contoso.com');
        expect(a.MarkImportance, Importance.Low);
        expect(a.SendSMSAlertToRecipients, hasLength(1));
        expect(a.SendSMSAlertToRecipients[0].Name, 'Phone');
        expect(a.SendSMSAlertToRecipients[0].PhoneNumber, '+15551234567');
        expect(a.ServerReplyWithMessage!.UniqueId, 'AAMkReplyTemplate=');
        expect(a.StopProcessingRules, isTrue);
        expect(a.Delete, isFalse);

        final legacy = rules[1];
        expect(legacy.Id, 'AQAAAAAAAAI=');
        expect(legacy.IsEnabled, isFalse);
        expect(legacy.IsNotSupported, isTrue);
        expect(legacy.Actions.Delete, isTrue);
        expect(rules.map((r) => r.DisplayName), [
          'Project mail',
          'Legacy rule',
        ]);
      },
    );

    test('omits MailboxSmtpAddress when not set', () async {
      server.nextResponse = getInboxRulesResponse;
      await GetInboxRulesRequest(server.service()).Execute();
      expect(elements(server.lastRequest, 'MailboxSmtpAddress'), isEmpty);
    });

    test('parses a response without InboxRules', () async {
      server.nextResponse = getInboxRulesEmptyResponse;
      final response = await GetInboxRulesRequest(server.service()).Execute();
      expect(response.Rules.OutlookRuleBlobExists, isFalse);
      expect(response.Rules.Count, 0);
    });

    test('parses CopyToFolder and the remaining recipient actions', () async {
      server.nextResponse = getInboxRulesCopyResponse;
      final response = await GetInboxRulesRequest(server.service()).Execute();
      expect(response.Rules.Count, 1);
      final rule = response.Rules[0];
      expect(rule.Id, 'AQAAAAAAAAM=');
      expect(rule.IsInError, isTrue);
      expect(rule.Conditions.SentToAddresses[0].Address, 'team@contoso.com');
      expect(rule.Conditions.SentOnlyToMe, isTrue);
      expect(rule.Conditions.ItemClasses.toList(), ['IPM.Note']);
      final a = rule.Actions;
      expect(a.CopyToFolder!.UniqueId, 'AAMkCopyFolder=');
      expect(a.CopyToFolder!.ChangeKey, 'AQAAAB==');
      expect(a.MoveToFolder, isNull);
      expect(
        a.ForwardAsAttachmentToRecipients[0].Address,
        'archive@contoso.com',
      );
      expect(a.PermanentDelete, isTrue);
      expect(a.RedirectToRecipients[0].Address, 'other@contoso.com');
      expect(a.SendSMSAlertToRecipients, isEmpty);
    });
  });

  group('UpdateInboxRules', () {
    Rule buildRule() {
      final rule = Rule()
        ..DisplayName = 'Move newsletters'
        ..Priority = 1;
      rule.Conditions.ContainsSubjectStrings.Add('Newsletter');
      rule.Conditions.FromAddresses.AddWithSmptpAddress('news@contoso.com');
      rule.Conditions.Importance = Importance.Low;
      rule.Conditions.Sensitivity = Sensitivity.Personal;
      rule.Conditions.FlaggedForAction = FlaggedForAction.FYI;
      rule.Conditions.WithinSizeRange.MinimumSize = 5;
      rule.Exceptions.IsMeetingRequest = true;
      rule.Actions.MoveToFolder = FolderId.fromWellKnownFolder(
        WellKnownFolderName.JunkEmail,
      );
      rule.Actions.MarkAsRead = true;
      rule.Actions.SendSMSAlertToRecipients.add(
        MobilePhone.withNumber('Me', '+15550001111'),
      );
      return rule;
    }

    test('writes create/set/delete operations', () async {
      server.nextResponse = updateInboxRulesSuccess;
      final setRule = buildRule()
        ..Id = 'AQAAAAAAAAE='
        ..DisplayName = 'Renamed rule'
        ..Priority = 2
        ..IsEnabled = false;
      final request = UpdateInboxRulesRequest(server.service())
        ..MailboxSmtpAddress = 'user@contoso.com'
        ..RemoveOutlookRuleBlob = true
        ..InboxRuleOperations = <RuleOperation>[
          CreateRuleOperation.withRule(buildRule()),
          SetRuleOperation.withRule(setRule),
          DeleteRuleOperation.withRuleId('AQAAAAAAAAI='),
        ];

      final response = await request.Execute();
      expect(response.Result, ServiceResult.Success);
      expect(response.Errors.Count, 0);

      final body = single(server.lastRequest, 'UpdateInboxRules');
      expect(body.namespaceUri, ewsMessagesNs);
      final children = body.childElements.map((e) => e.localName).toList();
      expect(children, [
        'MailboxSmtpAddress',
        'RemoveOutlookRuleBlob',
        'Operations',
      ]);
      expect(single(body, 'MailboxSmtpAddress').innerText, 'user@contoso.com');
      final remove = single(body, 'RemoveOutlookRuleBlob');
      expect(remove.namespaceUri, ewsMessagesNs);
      expect(remove.innerText, 'true');

      final operations = single(body, 'Operations');
      expect(operations.namespaceUri, ewsMessagesNs);
      expect(operations.childElements.map((e) => e.localName), [
        'CreateRuleOperation',
        'SetRuleOperation',
        'DeleteRuleOperation',
      ]);
      for (final op in operations.childElements) {
        expect(op.namespaceUri, ewsTypesNs);
      }

      // CreateRuleOperation: a rule without RuleId.
      final create = operations.childElements.elementAt(0);
      final createRule = single(create, 'Rule');
      expect(createRule.namespaceUri, ewsTypesNs);
      expect(elements(createRule, 'RuleId'), isEmpty);
      expect(createRule.childElements.map((e) => e.localName), [
        'DisplayName',
        'Priority',
        'IsEnabled',
        'IsInError',
        'Conditions',
        'Exceptions',
        'Actions',
      ]);
      expect(single(createRule, 'DisplayName').innerText, 'Move newsletters');
      expect(single(createRule, 'Priority').innerText, '1');
      expect(single(createRule, 'IsEnabled').innerText, 'true');
      expect(single(createRule, 'IsInError').innerText, 'false');

      final conditions = single(createRule, 'Conditions');
      expect(conditions.childElements.map((e) => e.localName), [
        'ContainsSubjectStrings',
        'FlaggedForAction',
        'FromAddresses',
        'Importance',
        'Sensitivity',
        'WithinSizeRange',
      ]);
      expect(
        single(
          single(conditions, 'ContainsSubjectStrings'),
          'String',
        ).innerText,
        'Newsletter',
      );
      expect(single(conditions, 'FlaggedForAction').innerText, 'FYI');
      final fromAddress = single(
        single(conditions, 'FromAddresses'),
        'Address',
      );
      expect(fromAddress.namespaceUri, ewsTypesNs);
      expect(single(fromAddress, 'EmailAddress').innerText, 'news@contoso.com');
      expect(single(conditions, 'Importance').innerText, 'Low');
      expect(single(conditions, 'Sensitivity').innerText, 'Personal');
      final size = single(conditions, 'WithinSizeRange');
      expect(size.childElements.map((e) => e.localName), ['MinimumSize']);
      expect(single(size, 'MinimumSize').innerText, '5');

      final exceptions = single(createRule, 'Exceptions');
      expect(exceptions.childElements.map((e) => e.localName), [
        'IsMeetingRequest',
      ]);
      expect(single(exceptions, 'IsMeetingRequest').innerText, 'true');

      final actions = single(createRule, 'Actions');
      expect(actions.childElements.map((e) => e.localName), [
        'MarkAsRead',
        'MoveToFolder',
        'SendSMSAlertToRecipients',
      ]);
      final moveFolder = single(
        single(actions, 'MoveToFolder'),
        'DistinguishedFolderId',
      );
      expect(moveFolder.namespaceUri, ewsTypesNs);
      expect(moveFolder.getAttribute('Id'), 'junkemail');
      final sms = single(
        single(actions, 'SendSMSAlertToRecipients'),
        'Address',
      );
      expect(single(sms, 'Name').innerText, 'Me');
      expect(single(sms, 'EmailAddress').innerText, '+15550001111');
      expect(single(sms, 'RoutingType').innerText, 'MOBILE');

      // SetRuleOperation: the rule carries its RuleId first.
      final set = operations.childElements.elementAt(1);
      final setRuleXml = single(set, 'Rule');
      expect(setRuleXml.childElements.first.localName, 'RuleId');
      expect(single(setRuleXml, 'RuleId').innerText, 'AQAAAAAAAAE=');
      expect(single(setRuleXml, 'DisplayName').innerText, 'Renamed rule');
      expect(single(setRuleXml, 'Priority').innerText, '2');
      expect(single(setRuleXml, 'IsEnabled').innerText, 'false');

      // DeleteRuleOperation: only the RuleId.
      final delete = operations.childElements.elementAt(2);
      expect(delete.childElements.map((e) => e.localName), ['RuleId']);
      expect(delete.childElements.single.namespaceUri, ewsTypesNs);
      expect(delete.childElements.single.innerText, 'AQAAAAAAAAI=');
    });

    test('raises UpdateInboxRulesException with mapped rule errors', () async {
      server.nextResponse = updateInboxRulesError;
      final create = CreateRuleOperation.withRule(buildRule());
      final set = SetRuleOperation.withRule(buildRule()..Id = 'AQAAAAAAAAE=');
      final request = UpdateInboxRulesRequest(server.service())
        ..InboxRuleOperations = <RuleOperation>[create, set];

      late UpdateInboxRulesException error;
      try {
        await request.Execute();
        fail('expected UpdateInboxRulesException');
      } on UpdateInboxRulesException catch (e) {
        error = e;
      }

      expect(error.ErrorCode, ServiceError.ErrorInboxRulesValidationError);
      expect(
        error.ErrorMessage,
        'Validation error occurred while processing inbox rules.',
      );
      expect(error.ServiceResponse.Result, ServiceResult.Error);
      expect(error.Errors.Count, 1);

      final opError = error.Errors[0];
      expect(opError.operationIndex, 1);
      expect(identical(opError.Operation, set), isTrue);
      expect(opError.Count, 2);
      expect(opError[0].RuleProperty, RuleProperty.ActionMoveToFolder);
      expect(opError[0].ErrorCode, RuleErrorCode.InvalidFolderId);
      expect(opError[0].ErrorMessage, 'The folder ID is invalid.');
      expect(opError[0].Value, 'AAMkBadFolder=');
      expect(opError[1].RuleProperty, RuleProperty.DisplayName);
      expect(opError[1].ErrorCode, RuleErrorCode.EmptyValueFound);
      expect(opError.map((e) => e.ErrorCode), [
        RuleErrorCode.InvalidFolderId,
        RuleErrorCode.EmptyValueFound,
      ]);

      // RemoveOutlookRuleBlob is always written; MailboxSmtpAddress is not.
      final body = single(server.lastRequest, 'UpdateInboxRules');
      expect(single(body, 'RemoveOutlookRuleBlob').innerText, 'false');
      expect(elements(body, 'MailboxSmtpAddress'), isEmpty);
    });

    test(
      'writes every remaining action and the date range in C# order',
      () async {
        server.nextResponse = updateInboxRulesSuccess;
        final rule = Rule()..DisplayName = 'All actions';
        rule.Conditions.WithinDateRange.Start = DateTime.utc(2024, 1, 1, 8);
        rule.Conditions.WithinDateRange.End = DateTime.utc(2024, 2, 1, 17, 30);
        rule.Conditions.WithinSizeRange.MaximumSize = 100;
        rule.Conditions.IsReadReceipt = true;
        rule.Conditions.SentToOrCcMe = true;
        final a = rule.Actions;
        a.AssignCategories.Add('Red');
        a.CopyToFolder = FolderId.fromUniqueId('AAMkCopy=');
        a.Delete = true;
        a.ForwardAsAttachmentToRecipients.Add(
          EmailAddress(smtpAddress: 'f1@contoso.com'),
        );
        a.ForwardToRecipients.Add(EmailAddress(smtpAddress: 'f2@contoso.com'));
        a.MarkImportance = Importance.High;
        a.PermanentDelete = true;
        a.RedirectToRecipients.Add(EmailAddress(smtpAddress: 'r@contoso.com'));
        a.ServerReplyWithMessage = ItemId.withUniqueId('AAMkTemplate=');
        a.StopProcessingRules = true;

        await (UpdateInboxRulesRequest(server.service())
              ..InboxRuleOperations = <RuleOperation>[
                CreateRuleOperation.withRule(rule),
              ])
            .Execute();

        final ruleXml = single(server.lastRequest, 'Rule');
        final conditions = single(ruleXml, 'Conditions');
        expect(conditions.childElements.map((e) => e.localName), [
          'IsReadReceipt',
          'SentToOrCcMe',
          'WithinDateRange',
          'WithinSizeRange',
        ]);
        final range = single(conditions, 'WithinDateRange');
        expect(range.childElements.map((e) => e.localName), [
          'StartDateTime',
          'EndDateTime',
        ]);
        expect(
          DateTime.parse(single(range, 'StartDateTime').innerText),
          DateTime.utc(2024, 1, 1, 8),
        );
        expect(
          DateTime.parse(single(range, 'EndDateTime').innerText),
          DateTime.utc(2024, 2, 1, 17, 30),
        );
        expect(
          single(
            single(conditions, 'WithinSizeRange'),
            'MaximumSize',
          ).innerText,
          '100',
        );

        final actions = single(ruleXml, 'Actions');
        expect(actions.childElements.map((e) => e.localName), [
          'AssignCategories',
          'CopyToFolder',
          'Delete',
          'ForwardAsAttachmentToRecipients',
          'ForwardToRecipients',
          'MarkImportance',
          'PermanentDelete',
          'RedirectToRecipients',
          'ServerReplyWithMessage',
          'StopProcessingRules',
        ]);
        for (final e in actions.childElements) {
          expect(e.namespaceUri, ewsTypesNs, reason: e.localName);
        }
        final copy = single(single(actions, 'CopyToFolder'), 'FolderId');
        expect(copy.namespaceUri, ewsTypesNs);
        expect(copy.getAttribute('Id'), 'AAMkCopy=');
        expect(single(actions, 'MarkImportance').innerText, 'High');
        expect(
          single(actions, 'ServerReplyWithMessage').getAttribute('Id'),
          'AAMkTemplate=',
        );
        expect(
          single(
            single(actions, 'RedirectToRecipients'),
            'EmailAddress',
          ).innerText,
          'r@contoso.com',
        );
      },
    );

    test('setting a predicate back to null removes it', () {
      final rule = Rule();
      rule.Conditions.WithinDateRange.Start = DateTime.utc(2024);
      rule.Conditions.WithinDateRange.Start = null;
      rule.Conditions.Importance = Importance.High;
      rule.Conditions.Importance = null;
      expect(rule.Conditions.WithinDateRange.Start, isNull);
      expect(rule.Conditions.Importance, isNull);
    });

    test('validation rejects empty or missing operations', () async {
      final request = UpdateInboxRulesRequest(server.service());
      expect(request.Validate, throwsA(isA<ArgumentException>()));
      request.InboxRuleOperations = <RuleOperation>[];
      expect(request.Validate, throwsA(isA<ArgumentException>()));
      // A rule without a display name fails Rule.InternalValidate.
      request.InboxRuleOperations = <RuleOperation>[
        CreateRuleOperation.withRule(Rule()),
      ];
      expect(request.Validate, throwsA(isA<ArgumentNullException>()));
      // A delete operation needs a RuleId.
      request.InboxRuleOperations = <RuleOperation>[DeleteRuleOperation()];
      expect(request.Validate, throwsA(isA<ArgumentNullException>()));
      // An inverted date range is a validation failure.
      final bad = Rule()..DisplayName = 'bad';
      bad.Conditions.WithinDateRange.Start = DateTime.utc(2025);
      bad.Conditions.WithinDateRange.End = DateTime.utc(2024);
      request.InboxRuleOperations = <RuleOperation>[
        CreateRuleOperation.withRule(bad),
      ];
      expect(request.Validate, throwsA(isA<ArgumentException>()));
      expect(server.requests, isEmpty);
    });
  });
}
