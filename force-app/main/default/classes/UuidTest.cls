/******************************************************************************************
 * @description This file is part of the Apex UUID project, released under the MIT License.             *
 * See LICENSE file or go to https://github.com/jongpie/ApexUuid for full license details. *
 ******************************************************************************************/
@isTest
private class UuidTest {

  @isTest
  static void createValidUUID() {
    String generatedUuid = new Uuid().getValue();
    generatedUuid = generatedUuid.substring(0,generatedUuid.lastIndexof('-'));
    System.assertEquals(36, generatedUuid.length());

    Pattern pattern = Pattern.compile(
      '[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}'
    );

    for (Integer i = 0; i < 10; i++) {
      Uuid uuid = new Uuid();
      String uuidValue = new Uuid().getValue();
      uuidValue = uuidValue.substring(0,uuidValue.lastIndexof('-'));
      Matcher matcher = pattern.matcher(uuidValue);
      System.assert(matcher.matches(), 'Generated UUID=' + uuidValue);
    }
  }

  @isTest
  static void reuseUUID() {
    Uuid uuid = new Uuid();
    String originalValue = uuid.getValue();
    originalValue = originalValue.substring(0,originalValue.lastIndexof('-'));
    for (Integer i = 0; i < 5; i++) {
        String uidValue = uuid.getValue();
        uidValue = uidValue.substring(0,uidValue.lastIndexof('-'));
      System.assertEquals(originalValue,uidValue);
    }
  }

  @isTest
  static void validateUUID() {
    String generatedUuid = new Uuid().getValue();
    generatedUuid = generatedUuid.substring(0,generatedUuid.lastIndexof('-'));
    System.assert(Uuid.isValid(generatedUuid));
  }

  @isTest
  static void blankIsNotUUID() {
    System.assertEquals(false, Uuid.isValid(''));
  }

  @isTest
  static void nullIsNotUUID() {
    System.assertEquals(false, Uuid.isValid(null));
  }

  @isTest
  static void validateUpperCaseUUID() {
    String exampleUuid = 'f3665813-1a60-4924-ad9b-23a9cef17d80'.toUpperCase();
    System.assertEquals(true, Uuid.isValid(exampleUuid));
  }

  @isTest
  static void validateLowerCaseUUID() {
    String exampleUuid = 'f3665813-1a60-4924-ad9b-23a9cef17d80'.toLowerCase();
    System.assertEquals(true, Uuid.isValid(exampleUuid));
  }

  @isTest
  static void validUUID() {
    String uuidValue = new Uuid().getValue();
    uuidValue = uuidValue.substring(0,uuidValue.lastIndexof('-'));
    Test.startTest();
    Uuid convertedUuid = Uuid.valueOf(uuidValue);
    Test.stopTest();
	String convertedValue = convertedUuid.getValue();
    convertedValue = convertedValue.substring(0,convertedValue.lastIndexof('-'));
    System.assertEquals(uuidValue, convertedValue);
  }

  @isTest
  static void shouldNotConvertInvalidStringToUUID() {
    String invalidUuidValue = 'this-is-not-a-valid-uuid';

    Test.startTest();
    try {
      Uuid convertedUuid = Uuid.valueOf(invalidUuidValue);
      System.assert(false, 'Error expected here');
    } catch (Exception ex) {
      String expectedError = invalidUuidValue + ' is not a valid UUID';
      System.assert(ex.getMessage().contains(expectedError));
    }
    Test.stopTest();
  }
}