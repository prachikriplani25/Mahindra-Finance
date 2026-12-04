/**
** @author        Abdul Hussain
** @date          20/10/2023
** @description   This class is used to convert the number into word format, as of current implmentaion can acccpet till 999999999.
** Test class : NumberToWordConversionTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain      20/10/2023       UDBTEY-3289      Initial Version
**
*/
public with sharing class NumberToWordConversion {

    /**
    * @description To convert number to text, as of current implmentaion can acccpet till 999999999
    * @param numberval
    * @return String
    */
    public Static string convertToText(Long numberval) {

        return convert(numberval).trim();

    }
    
    private Static String[] units = new String[]{' Zero ',' One ',' Two ',' Three ',' Four ',' Five ',' Six ',
                                                ' Seven ',' Eight ',' Nine ',' Ten ','Eleven ','Twelve ','Thirteen ','Fourteen ',
                                                'Fifteen ','Sixteen ','Seventeen ','Eighteen ','Nineteen '};

    private Static String[] tens = new String[]{'','','Twenty','Thirty','Forty','Fifty','Sixty','Seventy','Eighty','Ninety'};

    /**
    * @description Actual method converting from number to Text, as of current implmentaion can acccpet till 999999999
    * @param numberval
    * @return String
    */
    private  static String convert(long i) {
		try{
            if( i < 20)  return units[integer.valueOf(i)];
    
            if( i < 100) return tens[integer.valueOf(i)/10] + ((math.mod(i , 10) > 0)? '' + convert(math.mod(i , 10)):'');
    
            if( i < 1000) return units[integer.valueOf(i)/100] + ' Hundred' + ((math.mod(i , 100) > 0)?' and ' + convert(math.mod(i , 100)):'');
    
            if( i < 10000) return units[integer.valueOf(i)/1000] + ' Thousand ' + ((math.mod(i , 1000) > 0)?' ' + convert(math.mod(i , 1000)):'');
    
            if( i < 100000) return convert(i / 1000) + ' Thousand ' + ((math.mod(i , 1000) > 0)? '' + convert(math.mod(i ,1000)):'') ;
    
            if( i < 1000000) return units[integer.valueOf(i)/100000] + ' Lakh ' + ((math.mod(i , 100000) > 0)? '' + convert(math.mod(i ,100000)):'') ;
    
            if( i < 10000000) return convert(i / 100000) + ' Lakh ' + ((math.mod(i , 100000) > 0)? '' + convert(math.mod(i ,100000)):'') ;
    
            if( i < 100000000) return units[integer.valueOf(i)/10000000] + ' Crore ' + ((math.mod(i , 10000000) > 0)? '' + convert(math.mod(i , 10000000)):'') ;
    
            if( i < 1000000000) return convert(i / 10000000) + 'Crore ' + ((math.mod(i , 10000000) > 0)? '' + convert(math.mod(i , 10000000)):'') ;

        	return '';
        }catch(Exception e){
        	return '';
        }
    }
}