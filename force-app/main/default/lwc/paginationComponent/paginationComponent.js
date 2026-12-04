/**
 * @description       : This is generic pagination component, just provide how many records you want to view per page and the data.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 09-08-2023
 * @last modified by  : Rohit Goel
**/
import { LightningElement, api } from 'lwc';

export default class PaginationComponent extends LightningElement {

    totalRecords
    @api recordPerPage = 1;// Also make it inpjut from user
    totalPages = 0;
    pageNo = 1;
    get records() {
        return this.recordsToDisplay
    }
    @api
    set records(data) {
        if (data) {
            this.totalRecords = data
            console.log('total records ' + this.totalRecords);
            this.totalPages = Math.ceil(data.length / this.recordPerPage)
            console.log('total records ' + this.totalPages);
            this.prepareData()
        }
    }

    nextHandler(event) {
        if (this.pageNo < this.totalPages) {
            this.pageNo += 1;
            this.spinnerFlag = true;
            this.prepareData();
        }
    }

    // handler for clicking previous button
    previousHandler(event) {
        if (this.pageNo > 1) {
            this.pageNo -= 1;
            this.spinnerFlag = true;
            this.prepareData();
        }
    }

    // disable the previous button
    get disablePrevious() {
        return this.pageNo <= 1;
    }

    // disable the next button
    get disableNext() {
        return this.pageNo >= this.totalPages;
    }

    // function to create data by slicing the actual data as per the page we are on.
    prepareData() {

        let start = Number(this.pageNo - 1) * Number(this.recordPerPage);
        let end = Number(start) + Number(this.recordPerPage);
        this.recordsToDisplay = this.totalRecords.slice(start, end);
        this.dispatchEvent(new CustomEvent('pagination', {
            detail: {
                records: this.recordsToDisplay
            }
        }))
        this.spinnerFlag = false;

    }
}