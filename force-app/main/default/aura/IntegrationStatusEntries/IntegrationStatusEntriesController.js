({
    // To expand/collapse each individual status element
    expandCollapse: function(component, event, helper) {
    	component.set("v.isExpanded", !component.get("v.isExpanded"));
    },

    // Opens the modal popup for each component. Uses the component name listed in mapper record to create an instance
    // of the LWC component and pushes it to DOM. Additionally, for some components that need wider screen space, updates
    // CSS classes
    openPopup : function(component, event, helper) {
        let recordid = component.get("v.responseVar").Id;
        
            var navEvt = $A.get("e.force:navigateToSObject");
                navEvt.setParams({
                  "recordId": recordid,
                  "slideDevName": "detail"
                });
                navEvt.fire();        
        /*component.set("v.isModalOpen", true);
        let componentName = component.get("v.responseVar").Integration_Master__r.Component_Reference__c;
        $A.createComponent(
            componentName,{
                "aura:id": "componentContainer",
                "recordId": component.get("v.recordId"),
                "integrationChecklistRecordId": component.get("v.responseVar").Id,
                "isOwner": component.get("v.isOwner")
            },
            function (modalComponent, status, errorMessage) {
                if (status === "SUCCESS") {
                    var body = component.get("v.componentContainer");
                    body = [];
                    body.push(modalComponent);
                    component.set("v.printURL", "/c/IntegrationResultsPrintView.app?componentName=" + componentName + "&recordId=" + component.get("v.recordId") + "&integrationStatusRecordId=" + component.get("v.responseVar").Id);
                    component.set("v.componentContainer", body);
                    component.set("v.displayPEButton", component.get("v.responseVar").Integration_Master__r.Allow_PE_Retry__c);
                    if (component.get("v.responseVar").Status__c === "In Progress" || component.get("v.responseVar").Status__c === "Missing Pre-requisites") {
                        let requestInitiatedAt = component.get("v.responseVar").Status__c === "In Progress" ?
                            component.get("v.responseVar").Request_Initiated_At__c : component.get("v.responseVar").CreatedDate;
                        let allowInitiateAfter = component.get("v.responseVar").Integration_Master__r.Allow_Manual_Initiate_After__c;
                        if (requestInitiatedAt !== null && allowInitiateAfter !== null && 
                            new Date(new Date(requestInitiatedAt).getTime() + allowInitiateAfter * 60000) < new Date()) {
                            component.set("v.buttonLabel", 'Reinitiate');
                        } else {
                            component.set("v.buttonLabel", 'Reinitiate');
                        }
                    } else if (component.get("v.responseVar").Status__c === "Completed") {
                        let responseReceivedAt = component.get("v.responseVar").Response_Received_At__c;
                        let allowRefreshAfter = component.get("v.responseVar").Integration_Master__r.Allow_Refresh_After__c;
                        if (responseReceivedAt !== null && allowRefreshAfter !== null && allowRefreshAfter > 0 &&
                            new Date(new Date(responseReceivedAt).getTime() + allowRefreshAfter * 60000) < new Date()) {
                            component.set("v.buttonLabel", 'Refresh');
                        } else if (allowRefreshAfter != -1) {
                            component.set("v.buttonLabel", 'Refresh');
                        }
                    } else if (component.get("v.responseVar").Status__c === "Failed") {
                        component.set("v.buttonLabel", 'Retry');
                    }
                    var modalComponent = component.find("modalContainer");
                    $A.util.removeClass(modalComponent, "fullDeviceWidth");
                    $A.util.addClass(modalComponent, "standardDeviceWidth");
                } else {
                    throw new Error(errorMessage);
                }
            }
        );*/
    },

    // Closes popup. Also used as event handler method when close popup event is published from child component
    closePopup : function(component, event, helper) {
        component.set("v.isModalOpen", false);
        $A.get('e.force:refreshView').fire();
        var event = component.getEvent("refreshEvent");
        event.fire();
    },

    // Retry/Reinitiate/Refresh buttons call this method to re-trigger the interface. Actual implementation to retrigger
    // is part of the child LWC component
    retry : function(component, event, helper) {
        component.set('v.disableRetry',true);
        component.get("v.componentContainer")[0].retry();
    },

    // Retry with PE buttons call this method to re-trigger the interface. Actual implementation to retrigger
    // is part of the child LWC component - specifically for BRE and CIBIL.
    retrywithpe : function(component, event, helper) {
        component.get("v.componentContainer")[0].retrywithpe();
    },

    // Updates the options once a new ID is received
    refreshOptions : function(component, message, helper) {
        if (message !== null && message.getParam("integrationStatusRecordId") !== null) {
            let componentName = component.get("v.responseVar").Integration_Master__r.Component_Reference__c;
            component.set("v.printURL", "/c/IntegrationResultsPrintView.app?componentName=" + componentName + "&recordId=" + component.get("v.recordId") + "&integrationStatusRecordId=" + message.getParam("integrationStatusRecordId"));
            let controllerInstance = component.get("c.fetchIntegrationStatusRecord");
            controllerInstance.setParams({recordId: message.getParam("integrationStatusRecordId")});
            controllerInstance.setCallback(this, function (response) {
                let state = response.getState();
                if (state === "SUCCESS") {
                    var responseVar = response.getReturnValue();
                    component.set("v.buttonLabel", null);
                    component.set("v.displayPEButton", responseVar.Integration_Master__r.Allow_PE_Retry__c);
                    if (responseVar.Status__c === "In Progress" || responseVar.Status__c === "Pending") {
                        let requestInitiatedAt = responseVar.Status__c === "In Progress" ?
                            responseVar.Request_Initiated_At__c : responseVar.CreatedDate;
                        let allowInitiateAfter = responseVar.Integration_Master__r.Allow_Manual_Initiate_After__c;
                        if (requestInitiatedAt !== null && allowInitiateAfter !== null && 
                            new Date(new Date(requestInitiatedAt).getTime() + allowInitiateAfter * 60000) < new Date()
                            && responseVar.Is_Auto__c) {
                            component.set("v.buttonLabel", 'Reinitate');
                            component.set('v.disableRetry',false);
                        }
                    } else if (responseVar.Status__c === "Completed") {
                        let responseReceivedAt = responseVar.Response_Received_At__c;
                        let allowRefreshAfter = responseVar.Integration_Master__r.Allow_Refresh_After__c;
                        if (responseReceivedAt !== null && allowRefreshAfter !== null && 
                            new Date(new Date(responseReceivedAt).getTime() + allowRefreshAfter * 60000) < new Date()) {
                            component.set("v.buttonLabel", 'Refresh');
                            component.set('v.disableRetry',false);
                        }
                    } else if (responseVar.Status__c === "Failed") {
                        component.set("v.buttonLabel", 'Retry');
                        component.set('v.disableRetry',false);
                    }
                }
            });
            $A.enqueueAction(controllerInstance);
        }
    }
})