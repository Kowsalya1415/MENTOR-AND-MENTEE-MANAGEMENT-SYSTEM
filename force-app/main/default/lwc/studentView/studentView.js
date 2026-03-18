import { LightningElement, wire, track } from 'lwc';
import getStudentData from '@salesforce/apex/MentorMenteeController.getStudentData';

export default class StudentView extends LightningElement {

    @track student;
    @track academicList = [];
    @track activityList = [];
    @track reportList = [];
    @track error;

    // Fetch logged-in student's full details
    @wire(getStudentData)
    wiredStudent({ error, data }) {
        if (data) {
            this.student = data;

            // Related Lists
            this.academicList = data.Academic_Performances__r 
                ? data.Academic_Performances__r 
                : [];

            this.activityList = data.semester_activities__r 
                ? data.semester_activities__r 
                : [];

            this.reportList = data.Monthly_Mentoring_Reports__r 
                ? data.Monthly_Mentoring_Reports__r 
                : [];

            this.error = undefined;
        } 
        else if (error) {
            this.error = error;
            this.student = undefined;
        }
    }

    // Check if student data exists
    get hasData() {
        return this.student ? true : false;
    }
}