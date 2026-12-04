({
    init : function(component, event, helper) {
		let pageRef = component.get("v.pageReference");
        component.set("v.ApplNo", pageRef.state.c__ApplNo);
        component.set("v.CallParams", pageRef.state.c__CallParams);
        var action = component.get("c.getAppConstants");
        action.setParams({ applicationId : component.get("v.ApplNo") });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                
                component.set("v.appConstants", response.getReturnValue());
            }
            
            setTimeout(function() {
                
                document.getElementById("myForm").submit();
            }, 500);
            
        });
        $A.enqueueAction(action);
    }
})