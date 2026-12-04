({
    init: function (component, event, helper) {
        let pageRef = component.get("v.pageReference");
        
        // Construct the URL for the Lightning web component
        let url = "/one/one.app#" + btoa(JSON.stringify({
            componentDef: 'c:' + pageRef.state.c__lwc,
            attributes: {'genericParameter': pageRef.state}
        }));

        let formFactor = $A.get("$Browser.formFactor");
        
        var workspaceAPI = component.find("workspace");
        
        // Check if the component is running in a console
        var isConsole = false;
        
        workspaceAPI.isConsoleNavigation().then(function(response) {
            isConsole = response;
           
            // Now you can use the 'isConsole' variable as needed in your code.
            if (isConsole) {
                workspaceAPI.openTab({
                    url: url,
                    focus: true
                }).then(function(response) {
                    var newTabId = response;
                    let tabLabel;
                    // Get the opportunity name from the page reference state
                    let opportunityName = pageRef.state.c__opportunityName;
                    // Set the tab label
                    if (pageRef.state.c__lwc === 'dedupeScreen') {
                        tabLabel = "Dedupe"+ " | " + (opportunityName || "Opportunity");
                    } else if (pageRef.state.c__lwc === 'disbursementScreen') {
                        tabLabel = "Disbursement"+ " | " + (opportunityName || "Opportunity");
                    } else if (pageRef.state.c__lwc === 'tvrQuestionair') {
                        tabLabel = "Conduct TVR"+ " | " + (opportunityName || "Opportunity");
                    } else if (pageRef.state.c__lwc === 'branchOpsScreen') {
                        tabLabel = "Verify Document"+ " | " + (opportunityName || "Opportunity");
                    } else if (pageRef.state.c__lwc === 'docChecklistResponseViewer') {
                        tabLabel = "Verification Response" + (pageRef.state.c__tabLabel ? " | " + pageRef.state.c__tabLabel : "");
                    } else if (pageRef.state.c__tabLabel) {
                        tabLabel = pageRef.state.c__tabLabel;
                    }
                    // Close the original tab to prevent having two tabs
                    workspaceAPI.getEnclosingTabId().then(function(parentTabId) {
                        if (parentTabId !== newTabId) {
                            workspaceAPI.closeTab({tabId: parentTabId});
                        }
                    }).catch(function(error) {
                        console.error("Error closing extra tab:", error);
                    });   

                    workspaceAPI.setTabLabel({
                        tabId: newTabId,
                        label: tabLabel
                    });
                    workspaceAPI.setTabIcon({
                        tabId: newTabId,
                        icon: 'custom:custom17'//"utility:add_contact", //set icon you want to set
                    });
                }).catch(function(error) {
                    console.error("Error opening Tab:", error);
                });
                
            } else {
                if(formFactor !== 'DESKTOP'){

                  $A.createComponent(
                    `c:${pageRef.state.c__lwc}`, {genericParameter : pageRef.state},
                        (lwcCmp, status, errorMessage)=> {
                            if (status === "SUCCESS") {
                                var body = [];
                                body.push(lwcCmp);
                                component.set("v.body", body);
                                component.set('v.showComponent',true);
                            }
                            else if (status === "INCOMPLETE") {
                                console.log("No response from server or client is offline.");
                            }
                            else if (status === "ERROR") {
                                console.error("Error: " + errorMessage);
                            }
                        }
                      );
                }
                else{
                    // For Lightning Experience, open the URL in the same window but a new tab
                    window.open(url, '_blank');
                    window.history.back();
                }
            }
        }).catch(function(error) {
            console.error("Error checking console navigation:", error);
        });
        // Close the action panel and navigate back
        //  $A.get("e.force:closeQuickAction").fire();
        //window.history.back();
    },
})