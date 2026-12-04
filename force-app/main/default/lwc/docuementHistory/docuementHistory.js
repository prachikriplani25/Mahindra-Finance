import { LightningElement, api, wire, track } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import TIME_ZONE from "@salesforce/i18n/timeZone";
import getDocumentHistory from "@salesforce/apex/DocumentHistoryController.getDocumentHistory";

const FIELDS = ["Opportunity.RecordType.Name"];
const BASECOLUMNS = [
  { label: "Field type", fieldName: "fieldType", type: "text" },
  { label: "Document Name", fieldName: "documentName", type: "text" },
  {
    label: "Document Id",
    fieldName: "documentURL",
    type: "url",
    sortable: true,
    cellAttributes: { alignment: "left" },
    typeAttributes: {
      label: {
        target: "_blank",
        fieldName: "documentId",
        tooltip: "Click to view record",
      },
    },
  },
  {
    label: "Applicant Name",
    fieldName: "applicantURL",
    type: "url",
    sortable: true,
    cellAttributes: { alignment: "left" },
    typeAttributes: {
      label: {
        target: "_blank",
        fieldName: "applicantName",
        tooltip: "Click to view record",
      },
    },
  },
  {
    label: "Created/Modified Date",
    fieldName: "createdModifiedDate",
    type: "date",
    cellAttributes: { alignment: "left" },
    typeAttributes: {
      year: "numeric",
      month: "short",
      day: "2-digit",
      hour: "numeric",
      minute: "numeric",
      second: "numeric",
      timeZone: TIME_ZONE,
    },
  },
  { label: "Change Type", fieldName: "changeType", type: "text" },
  { label: "Upload Source", fieldName: "uploadSource", type: "text" },
  { label: "Uploaded By", fieldName: "uploadedBy", type: "text" },
];
export default class DocuementHistory extends NavigationMixin(
  LightningElement
) {
  @api recordId;
  @api recordPerPage; // Also make it inpjut from user  =10
  @api
  set openedNewPage(value) {
    this._newPage = value;
  }
  get openedNewPage() {
    return this._newPage;
  }

  baseColumns = BASECOLUMNS;
  documentHistory = [];
  renderFilter = false;
  constantMessage = "Something went wrong. Please refresh the browser.";
  spinnerFlag = true;
  totalPages;
  pageNo = 1;
  isError = false;
  error;
  selectedApplicant = 'All';
  selectedDocument = 'All';
  // used to show record details on the cloned page
  _newPageParams = {
    objectName: "",
    url: "",
  };

  get successBlock() {
    return (
      (this.documentHistory.length > 0 || this.filterApplied) &&
      !this.spinnerFlag &&
      !this.isError
    );
  }

  // we are opening same component again, ie whole component will be reconstructed using this variable to identify original or clone component
  @track recordsToDisplay = [];
  @track documentFilterOptions = [{ label: "All Documents", value: "All" }];
  @track applicantFilterOptions = [{ label: "All Applicants", value: "All" }];

  @wire(getDocumentHistory, { recordId: "$recordId" })
  wiredData({ error, data }) {
    if (data) {
      console.log(data);
      this.documentHistory = data;
      this.finalDateClone = this.documentHistory;
      const uniqueDocuments = [
        ...new Set(
          data
            .filter(
              (item) =>
                item.fieldType !== "" &&
                item.fieldType !== undefined &&
                item.fieldType !== null
            ) // Filter out undefined, null, and empty strings for fieldType
            .map((item) => item.fieldType)
        ),
      ].map((fieldType) => data.find((item) => item.fieldType === fieldType));

      const uniqueApplicant = [
        ...new Set(
          data
            .filter(
              (item) =>
                item.applicantId !== "" &&
                item.applicantId !== undefined &&
                item.applicantId !== null
            ) // Filter out undefined, null, and empty strings
            .map((item) => item.applicantId)
        ),
      ].map((applicantId) =>
        data.find((item) => item.applicantId === applicantId)
      );

      if (uniqueDocuments.length > 0) {
        uniqueDocuments.forEach((element, index) => {
          this.documentFilterOptions.push({
            label: element.fieldType,
            value: element.fieldType,
          });
        });
      }
      if (uniqueApplicant.length > 0) {
        uniqueApplicant.forEach((element, index) => {
          this.applicantFilterOptions.push({
            label: element.applicantName,
            value: element.applicantId,
          });
        });
      }
      console.log(this.documentFilterOptions);
      console.log(this.applicantFilterOptions);
      console.log("totalPages", this.totalPages);
      this.totalPages = Math.ceil(data.length / this.recordPerPage);
      this.renderFilter = true;
      this.spinnerFlag = false;
      this.isError = false;
    } else if (error) {
      console.error("Wire Error:", error.body.message);
      this.error = error;
      this.spinnerFlag = false;
      this.isError = true;
    }
  }

  // show error block
  get errorBlock() {
    return !this.spinnerFlag && this.isError;
  }
  // show pagination child component
  get showChildComponent() {
    return !this.spinnerFlag && !this.error;
  }
  paginationHandler(event) {
    this.recordsToDisplay = [...event.detail.records];
    this.spinnerFlag = false;
  }
  get sizeTable() {
    return this.recordsToDisplay.length;
  }

  handleNavigation() {
    let definition = {
      componentDef: "c:DocuementHistory",
      attributes: {
        recordId: this.recordId,
        openedNewPage: true,
        recordPerPage: 20,
      },
      // We are fixing record per page on cloned page
    };

    this[NavigationMixin.GenerateUrl]({
      type: "standard__webPage",
      attributes: {
        url: "/one/one.app#" + btoa(JSON.stringify(definition)),
      },
    }).then((url) => {
      window.open(url);
    });
  }

  handleApplicantFilterChange(event) {
    this.selectedApplicant = event.detail.value;
    this.handleFilterChange(this.selectedDocument, this.selectedApplicant);
  }

  handleDocumentFilterChange(event) {
    this.selectedDocument = event.detail.value;
    this.handleFilterChange(this.selectedDocument, this.selectedApplicant);
  }

  handleFilterChange(docSelected, applicantSelected) {
    if (docSelected == "All" && applicantSelected == "All") {
      this.recordsToDisplay = this.finalDateClone;
    } else if (docSelected == "All" && applicantSelected != "All") {
      this.recordsToDisplay = this.finalDateClone.filter(
        (r) => r.applicantId == applicantSelected
      );
    } else if (docSelected != "All" && applicantSelected == "All") {
      this.recordsToDisplay = this.finalDateClone.filter(
        (r) => r.fieldType == docSelected
      );
    } else {
      this.recordsToDisplay = this.finalDateClone
        .filter((r) => r.fieldType == docSelected)
        .filter((r) => r.applicantId == applicantSelected);
    }
    let pageinationComp = this.template.querySelector("c-pagination-component");
    if (pageinationComp) {
      pageinationComp.records = this.recordsToDisplay;
    }
  }
}