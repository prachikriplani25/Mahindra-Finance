/**
   * @description This class is used as JSON Parser for TimbleStatusJsonParser class
   */
public class TimbleStatusJsonParser{
	public String status;	//success
	public Cls_data data;
    public String application_no;
	public class Cls_data {
		public String transaction_id;	//727501c3ca9e0914a6fa6ebe1f462140222d4035f0a846336236e5a2df196e4c
		public boolean success;
		public String response_code;	//103
		public String response_message;	//No records found for the given ID or combination of inputs
        public Cls_message message;
		public String request_timestamp;	//2025-09-10 16:47:27.468782+05:30
		public String response_timestamp;	//2025-09-10 16:47:27.596057+05:30
	}
	public class Cls_message {
		public String url;	//https://glance-datastore.s3.amazonaws.com/safelens_manager/utils/PDF_REPORT/73b19a02-768a-4328-8c6a-dd7bc49ae289.pdf?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAW5YBUKMDWZE6JENR%2F20250910%2Fap-south-1%2Fs3%2Faws4_request&X-Amz-Date=20250910T111742Z&X-Amz-Expires=518400&X-Amz-SignedHeaders=host&X-Amz-Signature=1690287a711ec10294e1e0f9ef80e486b76b4547ac21da8b81dfe38b3b4fa638
		public Cls_remarks remarks;
	}
	public class Cls_remarks {
		public String remark;
    }
	public static TimbleStatusJsonParser parse(String json){
		return (TimbleStatusJsonParser) System.JSON.deserialize(json, TimbleStatusJsonParser.class);
	}
}