/******************************************************************************************
 * @description This file is part of the Apex UUID project, released under the MIT License.*
 * See LICENSE file or go to https://github.com/jongpie/ApexUuid for full license details. *
*****************************************************************************************
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           25/04/2024               	Added timestemp in getValue method, remaining methods kept as it is
                                                      remove the timestamp before passing the value fetched from getvalue method
                                                      if you want to use any other methods in this class.
**
*/
public without sharing class Uuid {
  private static final Integer HEX_BASE = HEX_CHARACTERS.length();
  private static final String HEX_CHARACTERS = '0123456789abcdef';
  private static final String HEX_PREFIX = '0x';
  private static final List<String> HEX_CHARACTER_LIST = HEX_CHARACTERS.split(
    ''
  );
  private static final Integer UUID_V4_LENGTH = 36;
  private static final String UUID_V4_REGEX = '[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}';
  
  /**
  * @description This method format UUID value
  * @param unformattedValue 
  * @return formated value
  */
  public static String formatValue(String unformattedValue) {
    final String invalidValueError =
      unformattedValue + ' is not a valid UUID value';

    // Remove any non-alphanumeric characters
    unformattedValue = unformattedValue.replaceAll('[^a-zA-Z0-9]', '');

    // If the unformatted value isn't even the right length to be valid, then throw an exception
    // Subtract 4 because the UUID_V4_LENGTH includes 4 '-' characters in the UUID pattern
    if (unformattedValue.length() != (UUID_V4_LENGTH - 4)){
      throw new UuidException(invalidValueError);
    }

    // UUID Pattern: 8-4-4-4-12
    String formattedValue =
      unformattedValue.substring(0, 8) +
      '-' +
      unformattedValue.substring(8, 12) +
      '-' +
      unformattedValue.substring(12, 16) +
      '-' +
      unformattedValue.substring(16, 20) +
      '-' +
      unformattedValue.substring(20);

    formattedValue = formattedValue.toLowerCase();

    if (!Uuid.isValid(formattedValue)){
      throw new UuidException(invalidValueError);
    }
    return formattedValue;
  }

  
  /**
  * @description This method check if passed is valid UUID
  * @param uuidValue 
  * @return boolean
  */
  public static Boolean isValid(String uuidValue) {
    if (String.isBlank(uuidValue)){
      return false;
    }
    if (uuidValue.length() != UUID_V4_LENGTH){
      return false;
    }
    Pattern uuidPattern = Pattern.compile(UUID_V4_REGEX.toLowerCase());
    Matcher uuidMatcher = uuidPattern.matcher(uuidValue.toLowerCase());

    return uuidMatcher.matches();
  }

  /**
  * @description This method generate new UUID
  * @param uuidValue 
  * @return Uuid
  */
  public static Uuid valueOf(String uuidValue) {
    return new Uuid(uuidValue);
  }

  private final String value;

  /**
  * @description Constructor
  */
  public Uuid() {
    this.value = this.generateValue();
  }

  private Uuid(String uuidValue) {
    this.value = Uuid.formatValue(uuidValue);
  }

  /**
  * @description This method returns UUID
  * @return Uuid
  */
  public String getValue() {
    return this.value + '-' + DateTime.now().format('ddMMyyyyhhmmssSSS');
  }

  private String generateValue() {
    String hexValue = EncodingUtil.convertToHex(Crypto.generateAesKey(128));

    // Version Calculation: (i & 0x0f) | 0x40
    // Version Format: Always begins with 4
    String versionShiftedHexBits = this.getShiftedHexBits(
      hexValue.substring(14, 16),
      this.convertHexToInteger('0x0f'),
      this.convertHexToInteger('0x40')
    );

    // Variant Calculation: (i & 0x3f) | 0x80
    // Variant Format: Always begins with 8, 9, A or B
    String variantShiftedHexBits = this.getShiftedHexBits(
      hexValue.substring(18, 20),
      this.convertHexToInteger('0x3f'),
      this.convertHexToInteger('0x80')
    );

    String uuidValue =
      hexValue.substring(0, 8) + // time-low
      hexValue.substring(8, 12) + // time-mid
      versionShiftedHexBits +
      hexValue.substring(14, 16) + // time-high-and-version
      variantShiftedHexBits +
      hexValue.substring(18, 20) + // clock-seq-and-reserved + clock-seq-low
      hexValue.substring(20); // node

    return Uuid.formatValue(uuidValue);
  }

  private String getShiftedHexBits(
    String hexSubstring,
    Integer lowerThreshold,
    Integer upperThreshold
  ) {
    Integer shiftedIntegerBits =
      (this.convertHexToInteger(hexSubstring) & lowerThreshold) |
      upperThreshold;
    return this.convertIntegerToHex(shiftedIntegerBits);
  }

  private Integer convertHexToInteger(String hexValue) {
    hexValue = hexValue.toLowerCase();

    if (hexValue.startsWith(HEX_PREFIX)){
      hexValue = hexValue.substringAfter(HEX_PREFIX);
    }
    Integer integerValue = 0;
    for (String hexCharacter : hexValue.split('')) {
      Integer hexCharacterIndex = HEX_CHARACTERS.indexOf(hexCharacter);

      integerValue = HEX_BASE * integerValue + hexCharacterIndex;
    }
    return integerValue;
  }

  private String convertIntegerToHex(Integer integerValue) {
    String hexValue = '';
    while (integerValue > 0) {
      Integer hexCharacterIndex = Math.mod(integerValue, HEX_BASE);

      hexValue = HEX_CHARACTER_LIST[hexCharacterIndex] + hexValue;
      integerValue = integerValue / HEX_BASE;
    }
    return hexValue;
  }

  private class UuidException extends Exception {
  }
}