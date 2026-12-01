/*
 * Exchange Web Services Managed API
 *
 * Copyright (c) Microsoft Corporation
 * All rights reserved.
 *
 * MIT License
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy of this
 * software and associated documentation files (the "Software"), to deal in the Software
 * without restriction, including without limitation the rights to use, copy, modify, merge,
 * publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons
 * to whom the Software is furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all copies or
 * substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED *AS IS*, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
 * INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
 * PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
 * FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
 * OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
 * DEALINGS IN THE SOFTWARE.
 */

import 'package:ews/Exceptions/ArgumentException.dart';

/// <summary>
/// Represents a time.
/// </summary>
class Time {
  /* private */
  late int hours;

  /* private */
  late int minutes;

  /* private */
  late int seconds;

  /// <summary>
  /// Initializes a new instance of Time.
  /// </summary>
  Time();

  /// <summary>
  /// Initializes a new instance of Time.
  /// </summary>
  /// <param name="minutes">The number of minutes since 12:00AM.</param>
  Time.fromMinutes(int minutes) {
    if (minutes < 0 || minutes >= 1440) {
      throw ArgumentException("Strings.MinutesMustBeBetween0And1439");
    }

    Hours = minutes ~/ 60;
    Minutes = minutes % 60;
    Seconds = 0;
  }

  /// <summary>
  /// Initializes a new instance of Time.
  /// </summary>
  /// <param name="dateTime">The DateTime to extract the time part of.</param>
  Time.fromDateTime(DateTime dateTime) {
    Hours = dateTime.hour;
    Minutes = dateTime.minute;
    Seconds = dateTime.second;
  }

  /// <summary>
  /// Initializes a new instance of Time.
  /// </summary>
  /// <param name="hours">The hours.</param>
  /// <param name="minutes">The minutes.</param>
  /// <param name="seconds">The seconds.</param>
  Time.fromParts(int hours, int minutes, int seconds) {
    Hours = hours;
    Minutes = minutes;
    Seconds = seconds;
  }

  /// <summary>
  /// Convert Time to XML Schema time.
  /// </summary>
  /// <returns>String in XML Schema time format.</returns>
  String ToXSTime() {
    return "${_asDoubleInts(Hours)}:${_asDoubleInts(Minutes)}:${_asDoubleInts(Seconds)}";
  }

  String _asDoubleInts(int value) {
    return value.toString().padLeft(2, '0');
  }

  /// <summary>
  /// Converts the time into a number of minutes since 12:00AM.
  /// </summary>
  /// <returns>The number of minutes since 12:00AM the time represents.</returns>
  int ConvertToMinutes() {
    return Minutes + (Hours * 60);
  }

  /// <summary>
  /// Gets or sets the hours.
  /// </summary>
  int get Hours => hours;

  set Hours(int value) {
    if (value >= 0 && value < 24) {
      hours = value;
    } else {
      throw ArgumentException("HourMustBeBetween0And23");
    }
  }

  /// <summary>
  /// Gets or sets the minutes.
  /// </summary>
  int get Minutes => minutes;

  set Minutes(int value) {
    if (value >= 0 && value < 60) {
      minutes = value;
    } else {
      throw ArgumentException("Strings.MinuteMustBeBetween0And59");
    }
  }

  /// <summary>
  /// Gets or sets the seconds.
  /// </summary>
  int get Seconds => seconds;

  set Seconds(int value) {
    if (value >= 0 && value < 60) {
      seconds = value;
    } else {
      throw ArgumentException("Strings.SecondMustBeBetween0And59");
    }
  }
}
