/*****************************************************************************/
/*   File : ofanacus.p                                                       */
/*   Purpose :   Program for create file for agent and customer              */
/*                                                                           */
/*****************************************************************************/
/* DATE     PGMR               ISSUE       DESCRIPTION                       */
/*---------------------------------------------------------------------------*/
/* 14Jun06  SA-ES AtosOrigin   6820        Initial Release                   */
/* 22Aug06  ES    AtosOrigin   6820-FU01   Mamagement of the new flag "DACC".*/
/* 05Set06  AS    AtosOrigin   6820-RW02   New management field mandatory    */
/*                                         for Oracle, if char blank use "." */
/*                                         if numeric use "0"                */
/* 05Set06  AS    AtosOriign   6820-RW03   change from province code to      */
/*                                         province name                     */
/* 06Set06  AS    AtosOrigin   6820-FU2    new management output file,create */
/*                                         separat file for office ttg and   */
/*                                         office oracle                     */
/* 27Sep06  ES    AtosOrigin   7147-RW01   Fix bug.                          */
/* 29Sep06  ES    AtosOrigin   6820-RW07   Fix bug.                          */
/* 24Oct06  SF    AtosOrigin   6820-RW09   no error if district is not found */
/* 15Nov06  AS    AtosOrigin   6820-RW10   insert control statprov           */
/* 10Mar08  SS    Engineering  7956        added some information for the    */
/*                                         error messages.                   */
/* 26Mar08  SS    Engineering  8061        downloaded brazilian accounting   */
/*                                         new fields.                       */
/* 16Jun08  SS    Engineering  8061-RW01   downloaded new fields always.     */
/* 18Jun08  SS    Engineering  8060        Added new input parameter offices */
/*                                         and their directories.            */
/* 05Sep08  ES    Engineering.IT 8251 - Modify estadual and municipal otuput.*/
/* 10Sep08  SF    Engineering  8251a - Bank Code default value for SAAD TP   */
/* 06Feb09  ES    Engineering.IT 8197      Added download of consortium code.*/
/* 20Nov09  ES    Engineering.IT 8197-RW01 Update chng-type.                 */
/* 24Nov09  ES    Engineering.IT 8197-RW02 Fix about procdt.                 */
/* 08Oct12  SS    Engineering.IT 38554     Added secondary and double pmt dir*/
/*                                         to manage brazilian financial flow*/
/* 10Dec13  SS    Engineering    44622     added new bank data fields for the*/
/*                                         agencies                          */
/* 24Mar15  AS    Eng            48532     Output change flag supplier from  */
/*                                         YES/NO to Y/N                     */
/*                                         Caps country names                */
/* 21Nov18  AS    ENG            57932     Field expiry-dt set to blank      */
/* 24Nov20  ES    ENG            62635     Download for JV.                  */
/* 03Jan22  AS    ENG            63971     JV Turkey                         */
/* 05Jan22  AS    ENG            63971-A   JV Turkey double download IF105   */
/* 10Jan22  AS    ENG            63971-B   JV Turkey add management account  */
/*                                         mode and Dload-dir                */
/* 11May22  ES    ENG            64673     Changed district value.           */
/*****************************************************************************/

{tt-office-dir.i}                                                    /* 8060 */

/* INPUT  parameters */
define input parameter ipl-debug as logical no-undo.
define input parameter table for tt-office-dir.                      /* 8060 */

/* OUTPUT parameters */
define output parameter opl-run-ok  as logical no-undo.
define output parameter opl-log     as char    no-undo.
define output parameter opl-log-err as char    no-undo.
define output parameter opl-cpy-log as log     no-undo.         /* 38554 */

/* LOCAL variable */
define variable vli-line-no        as int  no-undo.
define variable vlc-con-cd         as char no-undo.
define variable vll-active         as logi no-undo.              /*6820-FU01*/
define variable vlc-value          as char no-undo.              /*6820-FU01*/
define variable vlc-dir-agt        as char no-undo initial "N".  /*6820-FU01*/
define variable vli-i              as inte no-undo.              /*6820-FU01*/
define variable vll-saad-flg       as logi no-undo.              /* 8061 */
define variable vlc-saad-value     as char no-undo.              /* 8061 */ 
define variable vlc-office-dir     as char no-undo.              /* 8060 */
define variable vli-cpy            as int  no-undo.              /* 38554 */ 
define variable vlc-list-dir       as char no-undo.              /* 38554 */
define variable vlc-cpy-dir        as char no-undo.              /* 38554 */
define variable vlc-of-currcy-cd   as char no-undo.              /* 38554 */
define variable vli-line-no-acc-md as int  no-undo.              /*62635*/
define variable vlc-of-off-acc-md  as char no-undo.              /*62635*/
define variable vli-of-loc-acc-md  as inte no-undo.              /*62635*/
define variable vlc-acc-md         as char no-undo.              /*63971*/
define variable vlc-dload-dir      as char no-undo.              /*63971*/
define variable vll-opn-exp-acc-md as logi no-undo.              /*63971-B*/

/* TEMP-TABLE */
/*BEGIN 8197*/
define temp-table tt-range-date no-undo
      field fdate    as date
      field time-dal as char
      field time-al  as char
      index fdata-idx fdate.
/*END 8197*/

/* BUFFER */
define buffer b-agentdt for agentdt.
define buffer b-custodt for custodt.
define buffer b-agentdef for agentdef.
define buffer b-custdefn for custdefn.

/* TEMP-TABLE */
define temp-table tt-off no-undo                                /*6820-FU2*/
                  field off-nat   like office.off-cd            /*6820-FU2*/
                  field off-cd    like office.off-cd            /*6820-FU2*/
                  field of-off-cd like ofaccdtl.of-off-cd       /*6820-FU2*/
                  field of-loc-cd like ofaccdtl.of-loc-cd       /*6820-FU2*/
                  field of-mod-tp like ofaccdtl.of-mod-tp       /*6820-FU2*/
                  field of-dsec-dir as char                     /* 38554 */
                  field of-dpmt-dir as char                     /* 38554 */
                  index nat-idx as primary                      /*6820-FU2*/
                      off-nat.                                  /*6820-FU2*/


/* INCLUDE Definitions */
{ofinclud.i}
{aoa/srv/sys/init-sysflg.i}   /*6820-FU01*/
{filldtrg.i}                  /*8197*/

/****************************************************************************/
/*                               MAIN                                       */
/****************************************************************************/

opl-run-ok = YES.
opl-cpy-log = no.             /* 38554 */

/*#################################################
  function for open file: log, error log, outpu log
  #################################################*/
                                              /* 8060 Begin */
vlc-office-dir = "".  
vlc-of-currcy-cd = "".                        /* 38554 */ 
                                          
find first tt-office-dir no-lock no-error.                       
if available tt-office-dir then   
do: 
   if tt-office-dir.off-dir <> "" and tt-office-dir.off-dir <> ? then
      vlc-office-dir = tt-office-dir.off-dir.
   /* 38554 beg */
   if tt-office-dir.of-currcy-cd <> "" and tt-office-dir.of-currcy-cd <> ?
   then
      vlc-of-currcy-cd = tt-office-dir.of-currcy-cd.
   /* 38554 end */   
end.
                                              /* 8060 End */                

if-opn-log (input "CUS",                      /* anagraphic */
            input vlc-office-dir).            /* 8060 */
            


if-log (input "ofanacus.p - Start Log TRAVEL AGENCY MASTER DATA DOWNLOAD",
        input 2).


/*Check if there are consortiums to downlod.*/
/*BEGIN 8197*/
run check-cnsrt.ip. 

if return-value <> "0" then
do:
   if-log (input substitute("ofanacup.p - download with ERROR view file: &1",
                            vlc-path-err-log) , input 1).

   if-log (input "ofanacus.p - End Log TRAVEL AGENCY MASTER DATA DOWNLOAD",
           input 0).

   if-close-log( input "" ).

   assign opl-log     = vlc-path-log
          opl-log-err = vlc-path-err-log.

   return "0".

end.
/*END 8197*/
  

/* 6820-FU2 BEGIN */
/*#########################
  procedure for load office
  #########################*/

run load-tt.ip.
if return-value <> "0" then
do:
   if-log (input substitute("ofanacup.p - download with ERROR view file: &1",
                            vlc-path-err-log) , input 1).

   if-log (input "ofanacus.p - End Log TRAVEL AGENCY MASTER DATA DOWNLOAD",
           input 0).

   if-close-log( input "" ).

   assign opl-log = vlc-path-log
          opl-log-err = vlc-path-err-log.

   return "0".

end.

/*BEGIN 7147-RW01*/
/* CHECK SYSFLAG VALUE DACC*/
run sysfl-val-get (input "DACC", 
                   input  "*",
                   input  yes,
                   output vll-active,
                   output vlc-value).
/*END 7147-RW01*/

/* load the office for national / national regional and download */
for each tt-off no-lock break by tt-off.off-nat :

   /* when first national / nation regiona office open file */
   if first-of (tt-off.off-nat) then
   do:

      /* function open file output */
      if ipl-debug then if-dbg-log (input "",input "Start open output file").
      if-opn-exp (input tt-off.of-off-cd,      /* oracle office */
                  input tt-off.off-nat,        /* national office */
                  input vlc-office-dir).       /* 8060 */
      if ipl-debug then if-dbg-log (input "",input "End open output file").
    
      /* count number line in the output file */
      vli-line-no = 0.

      /* function Print Header */
      if ipl-debug then if-dbg-log (input "",input "Start write header file").
      if-wrt-header (input ?,                  /* interfaces sequence number */
                     input {&sdc-int-cus}).    /* interface name */
      if ipl-debug then if-dbg-log (input "",input "End write header file").

      /*BEGIN 62635*/
      /* function open file output */
      find first ofaccdtl 
           where ofaccdtl.off-cd = tt-off.off-nat
      no-lock no-error.
      
      if available ofaccdtl and
         ofaccdtl.of-double-IF105 and
         not can-find (first ofamcolo                                 /*63971*/
                       where ofamcolo.off-cd = ofaccdtl.off-cd        /*63971*/
                         and ofamcolo.of-off-cd = ofaccdtl.of-off-cd) /*63971*/
      then
      do:
      
         assign vlc-of-off-acc-md = ""
                vli-of-loc-acc-md = 0.
         
         find first ofamcolo
              where ofamcolo.off-cd = tt-off.off-nat
         no-lock no-error.
         if available ofamcolo then
            assign vlc-of-off-acc-md = ofamcolo.of-off-cd
                   vli-of-loc-acc-md = ofamcolo.of-loc-cd.
         else assign vlc-of-off-acc-md = tt-off.of-off-cd
                     vli-of-loc-acc-md = tt-off.of-loc-cd.
  
     
         if ipl-debug then if-dbg-log (input "",input "Start open output file").
         if-opn-exp-acc-md (input vlc-of-off-acc-md,  /* oracle office */
                     input tt-off.off-nat,            /* national office */
                     input if ofamcolo.of-dload-dir <> "" and
                              ofamcolo.of-dload-dir <> ?
                           then ofamcolo.of-dload-dir
                           else vlc-office-dir). 
         if ipl-debug then if-dbg-log (input "",input "End open output file").
    
         /* count number line in the output file */
         vli-line-no-acc-md = 0.
         vll-opn-exp-acc-md = YES.   /*63971-B*/
    
         /* function Print Header */
         if ipl-debug then if-dbg-log (input "",
                                       input "Start write header file acc-md").
         if-wrt-header-acc-md (input ?,        /* interfaces sequence number */
                               input {&sdc-int-cus}).    /* interface name */
         if ipl-debug then if-dbg-log (input "",
                                       input "End write header file acc-md").

      end.
      else do:     /*63971-B*/

         if vlc-acc-md <> ""
         then do:
      
           assign vlc-of-off-acc-md = ""
                  vli-of-loc-acc-md = 0.
         
           find first ofamcolo
                where ofamcolo.off-cd = tt-off.off-nat
                  and ofamcolo.acc-md = vlc-acc-md 
                  and ofamcolo.of-off-cd <> ofaccdtl.of-off-cd
           no-lock no-error.
           if available ofamcolo then
               assign vlc-of-off-acc-md = ofamcolo.of-off-cd
                      vli-of-loc-acc-md = ofamcolo.of-loc-cd.
           else assign vlc-of-off-acc-md = tt-off.of-off-cd
                       vli-of-loc-acc-md = tt-off.of-loc-cd.
  
           if ipl-debug 
              then if-dbg-log (input "",input "Start open output file").
         
           if-opn-exp-acc-md (input vlc-of-off-acc-md,  /* oracle office */
                              input tt-off.off-nat,     /* national office */
                              input if ofamcolo.of-dload-dir <> "" and
                                       ofamcolo.of-dload-dir <> ?
                                    then ofamcolo.of-dload-dir
                                    else vlc-office-dir). 
           if ipl-debug then if-dbg-log (input "",input "End open output file").
    
           /* count number line in the output file */
           vli-line-no-acc-md = 0.
           vll-opn-exp-acc-md = YES.    /*63971-B*/
    
           /* function Print Header */
           if ipl-debug then if-dbg-log (input "",
                                       input "Start write header file acc-md").
           if-wrt-header-acc-md (input ?,      /* interfaces sequence number */
                                 input {&sdc-int-cus}).    /* interface name */
  
           if ipl-debug then if-dbg-log (input "",
                                       input "End write header file acc-md").
      
         end.
      
      end.         /*63971-B*/
      
      /*END 62635*/
   
   end.
   

   /* 8061 verify brazilian office */            
   /* run sysflgck.p (input "SAAD",output vll-saad-flg,output vlc-saad-value).*/
   run sysfl-val-get (input "SAAD", 
                      input  tt-off.off-cd,
                      input  yes,
                      output vll-saad-flg,
                      output vlc-saad-value).
   /* 8061 */
            

   /*##################################
     procedure for write Body for agent
     ##################################*/
   run wrt-agentdt.ip (input tt-off.off-cd,
                       input tt-off.of-off-cd,
                       input tt-off.of-loc-cd,
                       input tt-off.of-mod-tp,
                       input vll-active,            /*7147-RW01*/
                       input vlc-value,             /*7147-RW01*/
                       input vll-saad-flg,          /* 8061 */
                                                    /*BEGIN 62635*/
                       input if vlc-of-off-acc-md <> "" and
                                vlc-of-off-acc-md <> ?
                             then vlc-of-off-acc-md
                             else tt-off.of-off-cd,
                       input if vli-of-loc-acc-md <> 0 and
                                vli-of-loc-acc-md <> ?
                             then vli-of-loc-acc-md
                             else tt-off.of-loc-cd).
                                                    /*END 62635*/


   /*#####################################
     procedure for write Body for customer
     #####################################*/
   run wrt-custodt.ip (input tt-off.off-cd,
                       input tt-off.of-off-cd,
                       input tt-off.of-loc-cd,
                       input tt-off.of-mod-tp,
                       input vll-saad-flg,           /* 8061 */
                                                     /*BEGIN 62635*/
                       input if vlc-of-off-acc-md <> "" and
                                vlc-of-off-acc-md <> ?
                             then vlc-of-off-acc-md
                             else tt-off.of-off-cd,
                       input if vli-of-loc-acc-md <> 0 and
                                vli-of-loc-acc-md <> ?
                             then vli-of-loc-acc-md
                             else tt-off.of-loc-cd).
                                                    /*END 62635*/




   /* when lats national / nation regiona office open file */
   if last-of (tt-off.off-nat) then
   do:

      /* function Print Tail */
      if ipl-debug then if-dbg-log (input "",input "Start write tail file").
      if-wrt-tail (input vli-line-no,          /*total line body*/
                   input string(vli-line-no)). /*check sum equal tot line body*/
      if ipl-debug then if-dbg-log (input "",input "End write tail file").
      
      /* function close output file */
      if-close-exp().
       
      /* 38554 beg */
      /* the new brazilian financial flow to manage a double flow :      */
      /* the interfaces with bookings in USD will be addressed to Benner */
      /* and those ones in BRL will be addressed to Oracle Finance.      */
      /* the agency master data have to be downloaded for both systems   */
      if vlc-of-currcy-cd <> "" and
         tt-off.of-dpmt-dir <> vlc-office-dir then
      do:
         vli-cpy = if-cpy-file(input vlc-path-export,
                               input vlc-office-dir,
                               input tt-off.of-dpmt-dir).
         
         if vli-cpy = 0 then
            if-log (input substitute(
                    "Copy file &1 to double pmt dir(&2): &3",  
                             vlc-path-export,
                             tt-off.of-dpmt-dir,
                             {&sdc-cp-mes}),
                       input 1).      
            
         else
            if-log (input substitute(
                    "Copy file &1 to double pmt dir(&2): &3 &4",  
                             vlc-path-export,
                             tt-off.of-dpmt-dir,
                             string(vli-cpy,"999"),
                             vlc-err[vli-cpy]),
                       input 1).          
         if ipl-debug 
            then if-dbg-log (input "",
                             input 
               substitute("Copy file &1 to double pmt dir",
                          vlc-path-export)).
         if lookup (tt-off.of-dpmt-dir,vlc-list-dir) = 0 then
            assign vlc-list-dir = substitute("&1,&2", vlc-list-dir, 
                                             tt-off.of-dpmt-dir). 
         assign opl-cpy-log = yes.
                                                                  
      end.
        
      if vlc-of-currcy-cd <> "" and
         tt-off.of-dsec-dir <> vlc-office-dir and
         tt-off.of-dsec-dir <> tt-off.of-dpmt-dir then
      do:
         vli-cpy = if-cpy-file(input vlc-path-export,
                               input vlc-office-dir,
                               input tt-off.of-dsec-dir).
        
         if vli-cpy = 0 then
            if-log (input substitute(
                    "Copy file &1 to secondary download dir(&2): &3",  
                             vlc-path-export,
                             tt-off.of-dsec-dir,
                             {&sdc-cp-mes}),
                       input 1).      
            
         else
            if-log (input substitute(
                    "Copy file &1 to secondary download dir(&2): &3 &4",  
                             vlc-path-export,
                             tt-off.of-dsec-dir,
                             string(vli-cpy,"999"),
                             vlc-err[vli-cpy]),
                       input 1).          
         if ipl-debug 
            then if-dbg-log (input "",
                             input 
               substitute("Copy file &1 to secondary download dir",
                          vlc-path-export)).
         if lookup (tt-off.of-dsec-dir,vlc-list-dir) = 0 then
            assign vlc-list-dir = substitute("&1,&2", vlc-list-dir, 
                                             tt-off.of-dsec-dir).  
         assign opl-cpy-log = yes. 
      end.      
      /* 38554 end */


      /*BEGIN 62635*/
      /* function open file output */
      find first ofaccdtl 
           where ofaccdtl.off-cd = tt-off.off-nat
      no-lock no-error.
      if available ofaccdtl and
         ofaccdtl.of-double-IF105 and
         not can-find (first ofamcolo                                 /*63971*/
                       where ofamcolo.off-cd = ofaccdtl.off-cd        /*63971*/
                         and ofamcolo.of-off-cd = ofaccdtl.of-off-cd) /*63971*/
      then do:
         /* function Print Tail */
         if ipl-debug then if-dbg-log (input "",
                                       input "Start write tail file acc-md").
         if-wrt-tail-acc-md (input vli-line-no-acc-md,     /*total line body*/
                      input string(vli-line-no-acc-md)).
         if ipl-debug then if-dbg-log (input "",
                                       input "End write tail file acc-md").

         /* function close output file */
         if-close-exp-acc-md().
       
      end.
      /*END 62635*/
      else do:
         if vlc-acc-md <> ""
         then do:
      
           find first ofamcolo
                where ofamcolo.off-cd = ofaccdtl.off-cd
                  and ofamcolo.acc-md = vlc-acc-md 
                  and ofamcolo.of-off-cd <> ofaccdtl.of-off-cd
           no-lock no-error.
           if available ofamcolo then
           do:
             /* function Print Tail */
             if ipl-debug then if-dbg-log (input "",
                                       input "Start write tail file acc-md").
             if-wrt-tail-acc-md (input vli-line-no-acc-md,  /*total line body*/
                      input string(vli-line-no-acc-md)).
             if ipl-debug then if-dbg-log (input "",
                                       input "End write tail file acc-md").

             /* function close output file */
             if-close-exp-acc-md().
           end.
        end.
      end.
      
   end.

end. /* for each tt-off ... */

/* 6820-FU2 END */

if opl-run-ok = NO 
then if-log (input substitute("ofanacup.p - download with ERROR view file: &1",
                   vlc-path-err-log) , input 1).

if-log (input "ofanacus.p - End Log TRAVEL AGENCY MASTER DATA DOWNLOAD",
        input 0).


if-close-log( input "" ).


/* 38554 beg */
do vli-i = 1 to num-entries(vlc-list-dir):
   vlc-cpy-dir = entry(vli-i,vlc-list-dir).
   if vlc-cpy-dir <> ""  and 
      vlc-cpy-dir <> ?   then
   do:
      if-cpy-file(input vlc-path-log,
                  input vlc-office-dir,
                  input vlc-cpy-dir).
      if-cpy-file(input vlc-path-err-log,
                  input vlc-office-dir,
                  input vlc-cpy-dir).
   end.   
end.
/* 38554 end */

assign opl-log = vlc-path-log
       opl-log-err = vlc-path-err-log.

return "0".


/***************************************************************************/
/***************************** PROCEDURE ***********************************/
/***************************************************************************/

procedure wrt-agentdt.ip:
/*--------------------------------------------------------------------------
  Purpose: write agentdt    
  Parameters: ipc-off-cd office code
  Notes:
  --------------------------------------------------------------------------*/
/************************** Definitions *************************************/
define input parameter ipc-off-cd    as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-off-cd as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-loc-cd as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-mod-tp as char no-undo.           /*6820-FU2*/
define input parameter ipl-active    as logi no-undo.           /*7147-RW01*/
define input parameter ipc-value     as char no-undo.           /*7147-RW01*/
define input parameter ipl-saad-flg  as logi no-undo.           /* 8061 */
define input parameter ipc-of-off-acc-md as char no-undo.       /*62635*/
define input parameter ipc-of-loc-acc-md as char no-undo.       /*62635*/

/* variable */

/************************** Main ********************************************/

if-log (input "Start load AGENTDT - list agency ",input 0).

/* write in the log the agency download */
if-list-ac (input "Agency",
            input "Agency name",
            input "Office",
            input "Error").

BLK-AGT:
for each agentdt
   where agentdt.off-cd = ipc-off-cd                   /*6820-FU2*/
     and agentdt.gl-loaded = NO no-lock: 
   

   if ipl-debug then 
   do:
        if-dbg-log (input "", input vlc-line).
        if-dbg-log (input "AGENTDT",
                    input substitute("&1 AGT:&2 ADMIN-ID:&3 OFF:&4",
                                     "Load posting",agentdt.agent-id,
                                     agentdt.admin-id,agentdt.off-cd)).
   end.
   
 
   if agentdt.con-cd = "" or agentdt.con-cd = ? then
   do:   
      /*Find the consortium code*/
      find first agtcnsrt 
           where agtcnsrt.agent-id = agentdt.agent-id 
             and (agtcnsrt.st-date = today or agtcnsrt.st-date < TODAY) and
                 (agtcnsrt.en-date = today or agtcnsrt.en-date > TODAY)
           no-lock no-error.

      if available agtcnsrt 
      then vlc-con-cd = agtcnsrt.con-cd.
      else vlc-con-cd = "".
   end.
   else vlc-con-cd = agentdt.con-cd.


   /*7147-RW01*/
   vlc-dir-agt = "N".
         
   /* Used "do" instead of "lookup" to not have problem of spase
    * between comma/code or code/comma of the vlc-value (list of codes)*/
   if ipl-active and
      vlc-con-cd <> ""
   then do:

      do vli-i = 1 to num-entries(ipc-value):
                            
         if vlc-con-cd = trim(entry(vli-i,ipc-value))
         then vlc-dir-agt = "Y".
                                  
      end.
   end.
   /*7147-RW01*/
   
          
   if ipl-debug then if-dbg-log (input "AGTCNSRT",
                                 input substitute("&1 CON-CD:&2",
                                                  "Find consortium",
                                                  vlc-con-cd)).

   /* Find agent definition */
   find first agentdef
        where agentdef.agent-id = agentdt.agent-id no-lock no-error.
   if not available agentdef
   then do:
      if-err-log (input "ofanacus.p AGENTDEF ",
                  input substitute ("&1&2","Agency not found AGT:",
                                           agentdt.agent-id)).

     /* write in the log the agency download */
     if-list-ac (input agentdt.agent-id,
                 input agentdt.agt-name,
                 input agentdt.off-cd,
                 input {&sdc-error}).
      
     next BLK-AGT.
   end.

   if ipl-debug then if-dbg-log (input "AGENTDEF",
                                 input substitute("&1 AGT:&2",
                                                  "Find agency def",
                                                  agentdt.agent-id)).

   /*BEGIN 6820-RW07*/
   if agentdef.pmt-tm-cd = "" or
      agentdef.pmt-tm-cd = ?
   then do:
      if-err-log (input "ofanacus.p AGENTDEF ",
/* 7956           input substitute ("&1 for agency &3", */
/* 7956-RW03      input substitute ("&1 for agency &2,&3",       */
/* 7956-RW03 */   input substitute ("&1 for agency &2;&3",
                                    "Agency Payment terms blank",
                                    agentdef.agent-id,
/* 7956 */                          "insert payment code for agency")).

      /* write in the log the agency download */
      if-list-ac (input agentdt.agent-id,
                  input agentdt.agt-name,
                  input agentdt.off-cd,
                  input {&sdc-error}).
      
      next BLK-AGT.
   end.
   /*END 6820-RW07*/
 
   /* Find table address */
   find first address 
        where address.address-id = agentdef.address-id no-lock no-error.
   if not available address 
   then do:
      if-err-log (input "ofanacus.p ADDRESS ",
/* 7956           input substitute ("&1&2 for agency &3", */
/* 7956 */        input substitute ("&1&2 for agency &3;&4",
                                    "Address not found ADDRESS-ID:",
                                    agentdef.address-id,agentdt.agent-id,
/* 7956 */                          "insert address-id for agency")).

      /* write in the log the agency download */
      if-list-ac (input agentdt.agent-id,
                  input agentdt.agt-name,
                  input agentdt.off-cd,
                  input {&sdc-error}).
      
      next BLK-AGT.
   end.

   /*BEGIN 6820-RW07*/
   if address.city = "" or
      address.city = ?
   then do:
      if-err-log (input "ofanacus.p ADDRESS ",
/* 7956           input substitute ("&1&2 for agency &3", */
/* 7956 */        input substitute ("&1&2 for agency &3;&4",
                                    "Address city blank ADDRESS-ID:",
                                    agentdef.address-id,agentdt.agent-id,
/* 7956 */                          "insert address city for agency")).

      /* write in the log the agency download */
      if-list-ac (input agentdt.agent-id,
                  input agentdt.agt-name,
                  input agentdt.off-cd,
                  input {&sdc-error}).
      
      next BLK-AGT.
   end.
   /*END 6820-RW07*/
   
   if ipl-debug then if-dbg-log (input "ADDRESS",
                                 input substitute("&1 ADDRESS-ID:&2",
                                                  "Find address",
                                                  address.address-id)).
   /* Find Country */
   find first country 
        where country.cntry-cd = address.cntry-cd no-lock no-error.
   if not available country     
   then do:
      if-err-log (input "ofanacus.p COUNTRY ",
/* 7956           input substitute ("&1&2 for agency &3", */
/* 7956 */        input substitute ("&1&2 for agency &3;&4",                   
                                    "Country not found CNTRY-CD:",
                                    address.cntry-cd,agentdt.agent-id,
/* 7956 */                          "insert country code for agency")).
     
      /* write in the log the agency download */
      if-list-ac (input agentdt.agent-id,
                  input agentdt.agt-name,
                  input agentdt.off-cd,
                  input {&sdc-error}).
      
      next BLK-AGT.
   end.
   
   if ipl-debug then if-dbg-log (input "COUNTRY",
                          input substitute("&1 CNTRY-CD:&2 USE-DISTRICT:&3",
                                                  "Find country",
                                                  country.cntry-cd,
                                                  country.use-district)).

   if country.use-district and
      address.district-cd <> "" and            /*6820-RW07*/
      address.district-cd <> ? then            /*6820-RW07*/
   do: 
      /* Find District */
      find first district
           where district.cntry-cd    = address.cntry-cd
             and district.state-cd    = address.state-cd
             and district.district-cd = address.district-cd no-lock no-error.
      if available district then do:
         if ipl-debug then if-dbg-log (input "DISTRICT",
                               input substitute("&1 STATE-CD:&2 
                                               DISTRICT-CD:&3",
                                              "Find district",
                                              district.state-cd,
                                              district.district-cd)).
      end. 
   end.

   
   if address.state-cd <> "" and              /*6820-RW07*/
      address.state-cd <> ?                   /*6820-RW07*/
   then do:
      /* 6820-RW03 find province name */
      find first statprov
           where statprov.cntry-cd = country.cntry-cd
             and statprov.state-cd = address.state-cd no-lock no-error.
      if not available statprov
      then do:

         if-err-log (input "ofanacus.p STATPROV ",
/* 7956              input substitute ("&1&2 &3&4 for agency &5",*/
/* 7956-RW03         input substitute ("&1&2 &3&4 for agency &5,&6",   */
/* 7956-RW03 */      input substitute ("&1&2 &3&4 for agency &5;&6",
                              "Statprov not found CNTY-CD:", country.cntry-cd,
                              " STATE-CD:", address.state-cd,
                              agentdt.agent-id,
/* 7956 */                    "insert country and province codes for agency")).
 
         /* write in the log the agency download */
         if-list-ac (input agentdt.agent-id,
                     input agentdt.agt-name,
                     input agentdt.off-cd,
                     input {&sdc-error}).
       
         next BLK-AGT.
      end.

      if ipl-debug then if-dbg-log (input "STATPROV",
                                 input substitute("&1 CNTRY-CD:&2 STATE-CD:&3",
                                                  "Find statprov def",
                                                  country.cntry-cd,
                                                  address.state-cd)).
      /* 6820-RW03 END */

   end.  /*6820-RW07*/
   
   /* 8061 Begin  readed additional agency information for brazilian office */
   if ipl-saad-flg then 
   do:
      /* Find table addrdet */
     find addrdett where addrdett.address-id = agentdef.address-id 
                   no-lock no-error.
     if not available addrdett 
     then do:
        if-err-log (input "ofanacus.p ADDRDETT ",
                    input substitute ("&1&2 for agency &3;&4",
                                      "Address detail not found ADDRESS-ID:",
                                      agentdef.address-id,agentdt.agent-id,
                                      "insert address detail for agency")).

        /* write in the log the agency download */
        if-list-ac (input agentdt.agent-id,
                    input agentdt.agt-name,
                    input agentdt.off-cd,
                    input {&sdc-error}).
      
        next BLK-AGT.
     end.  /* not avail addrdett */
        /* Find table brcity */
     find first brcity where brcity.city-name = address.city and
                             brcity.state-cd  = address.state-cd
          no-lock no-error.
     if not available brcity 
     then do:
        if-err-log (input "ofanacus.p BRCITY ",
                    input substitute ("&1&2 for agency &3;&4",
                                      "Address city not found ADDRESS-ID:",
                                      agentdef.address-id,agentdt.agent-id,
                                      "insert brazilian city for agency")).

        /* write in the log the agency download */
        if-list-ac (input agentdt.agent-id,
                    input agentdt.agt-name,
                    input agentdt.off-cd,
                    input {&sdc-error}).
      
        next BLK-AGT.
     end. /* not avail brcity */
   end.  /* if ipl-saad-flg */  
   /* 8061 End */
   /* update agentdt */
   BLK-AGT-TRN:
   do transaction:
   
      /******************************** 
        CHANGE GL-LOADED flag to FALSE 
        *******************************/

      /* Check if the record is not available or lock */
      find first b-agentdt 
           where rowid(b-agentdt) = rowid(agentdt) 
           exclusive-lock no-wait no-error.
      if not available b-agentdt or locked b-agentdt then
      do:
         if-err-log (input "ofanacus.p AGENTDT ",
                     input substitute ("&1&2",
                                       "LOCKED record AGT:",agentdt.agent-id)).
    
         /* write in the log the agency download */
         if-list-ac (input agentdt.agent-id,
                     input agentdt.agt-name,
                     input agentdt.off-cd,
                     input {&sdc-error}).
 
         undo BLK-AGT-TRN, next BLK-AGT.
      end.

      assign b-agentdt.gl-loaded = YES.   


      if ipl-debug then if-dbg-log (input "AGENTDT",
                                    input substitute("&1 AGT:&2",
                                                     "Update flag GL-LOADED",
                                                     b-agentdt.agent-id)).
      /*Release the table*/
      release b-agentdt.
      
      find first b-agentdt 
           where rowid(b-agentdt) = rowid(agentdt) no-lock no-error.
      if not available b-agentdt then
      do:
         if-err-log (input "ofanacus.p AGENTDT ",
                     input substitute ("&1&2",
                                       "RELEASE record AGT:",agentdt.agent-id)).

         /* write in the log the agency download */
         if-list-ac (input agentdt.agent-id,
                     input agentdt.agt-name,
                     input agentdt.off-cd,
                     input {&sdc-error}).
         
         undo BLK-AGT-TRN, next BLK-AGT.
      end.

   end.  /* end BLK-AGT-TRN */
   
   
   /* counter line write */
   vli-line-no = vli-line-no + 1.

   /* write the record on file */
   run create-body.ip(input agentdt.chng-type,
                      input agentdt.admin-id,
                      input agentdt.agent-id,
                      input vlc-con-cd,
                      input agentdt.agt-name,
                      input agentdt.address-1,
                      input agentdt.address-2,
                      input agentdt.city,
                      input if country.use-district  and
                               address.district-cd <> "" and  /*6820-RW07*/
                               address.district-cd <> ?  and  /*6820-RW07*/
                               available district             /*6820-RW09*/
                            then district.district-cd    /*64673*district-nm*/
                            else ".",
                      input agentdt.zip-cd,
                      input if address.state-cd <> "" and     /*6820-RW10*/
                               address.state-cd <> ?  and     /*6820-RW10*/
                               available statprov 
                            then statprov.state-nm            /*6820-RW03*/
                            else ".",                         /*6820-RW07*/
                      input caps(country.cntry-nm),           /*TTG-48532*/
                      input agentdt.agt-class,
                      input agentdt.agt-vatcd,
                      input ipc-of-off-cd,               /*6820-FU2*/
                      input ipc-of-loc-cd,               /*6820-FU2*/
                      input agentdef.agt-pmt-type,
                      input agentdt.pmt-tm-cd,
                      input agentdef.agt-ctc,
                      input address.phone-1,
                      input address.phone-2,
                      input address.fax-num,
                      input address.email-addr,
                      input address.email-addr2,
                      input ipc-of-mod-tp,               /*6820-FU2*/
                      input vlc-dir-agt,                 /*6820-FU01*/
                      input agentdef.of-agt-fop,
                                                       /* 8061 Begin */
                      input if ipl-saad-flg and available addrdett then
                            addrdett.street-cd else "", 
                      input if ipl-saad-flg and available addrdett then
                            addrdett.street-name else "",
                      input if ipl-saad-flg and available addrdett then
                            string(addrdett.street-num,"9999999999") else "",
                      input if ipl-saad-flg and available brcity then 
                            string(brcity.city-cd,"9999999") else "",
                      input if ipl-saad-flg and available brcity then
                            brcity.state-cd else "",
                      input if /* ipl-saad-flg and  8061 RW01 */
                             available country then
                            country.cntry-cd else "",
                      input if ipl-saad-flg and available addrdett then
                            addrdett.bairro else "",
                      input if ipl-saad-flg and available addrdett then
                            addrdett.complement else "",
                      input agentdef.tax-level-cd,  /* 8061 RW01 */ 
                            /* if ipl-saad-flg then agentdef.tax-level-cd
                            else "",   8061 RW01 */
                      input if agentdef.agt-estadual <> 0 and         /*8251*/
                               agentdef.agt-estadual <> ?             /*8251*/
                            then string(agentdef.agt-estadual)        /*8251*/
                            else "",
                      input if agentdef.agt-municipal <> 0 and        /*8251*/
                               agentdef.agt-municipal <> ?            /*8251*/
                            then string(agentdef.agt-municipal)       /*8251*/
                            else "", 
                      input /* if ipl-saad-flg then    8061 RW01 */
                            agentdef.bank-cd,
                            /* else "",                8061 RW01 */ 
                      input /* if ipl-saad-flg then    8061 RW01 */ 
                            agentdef.bank-act,
                            /* else "",                8061 RW01 */
                      input /* if ipl-saad-flg then    8061 RW01 */ 
                            agentdef.agt-fisccd
                            /* else ""                 8061 RW01 */  
                            ,       /* 8061 End */
                      input agentdef.bank-name,                /* 44622 beg */
                      input agentdef.bic-cd,
                      input agentdef.aba-cd,
                      input agentdef.currcy-cd,
                      input agentdef.iban-cd,
                   /* input string(agentdef.is-supplier,"Yes/No"), *TTG-48532*/
                      input string(agentdef.is-supplier,"Y/N"),   /*TTG-48532*/
                      input "",      /*57932*/
                      input agentdt.acc-md-admin-id,              /*62635*/
                      input ipc-of-off-acc-md,                    /*62635*/
                      input ipc-of-loc-acc-md).                   /*62635*/



                         /* 57932 *
                          * if agentdef.expiry-dt <> ? then
                          *     if-date-eur(agentdef.expiry-dt)
                          *  else "31122100").    /*TTG-48532 format DDMMYYYY*/
                          *57932*/
                         /* else "31/12/2100"). * 44622 end * TTg-48532*/
                         
   /* write in the log the agency download */
   if-list-ac (input agentdt.agent-id,
               input agentdt.agt-name,
               input agentdt.off-cd,
               input "").

end.  /*for each b-agentdt*/

if-log (input "End load AGENTDT",input 2).

return "0".

end procedure.



procedure wrt-custodt.ip:
/*--------------------------------------------------------------------------
  Purpose: write custodt    
  Parameters:
  Notes:                                 
  --------------------------------------------------------------------------*/
/************************** Definitions *************************************/
define input parameter ipc-off-cd    as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-off-cd as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-loc-cd as char no-undo.           /*6820-FU2*/
define input parameter ipc-of-mod-tp as char no-undo.           /*6820-FU2*/
define input parameter ipl-saad-flg  as logi no-undo.           /* 8061 */
define input parameter ipc-of-off-acc-md as char no-undo.       /*62635*/
define input parameter ipc-of-loc-acc-md as char no-undo.       /*62635*/

/************************** Main ********************************************/

if-log (input "Start load CUSTODT - list customer ",input 0).

/* write in the log the agency download */
if-list-ac (input "Customer",
            input "Customer name",
            input "office",
            input "Error").

BLK-CUS:
for each custodt
   where custodt.off-cd = ipc-off-cd            /*6820-FU2*/
     and custodt.gl-loaded = NO no-lock:  
   
   if ipl-debug then 
   do:
       if-dbg-log (input "", input vlc-line).
       if-dbg-log (input "CUSTODT",
                   input substitute("&1 CUS:&2 ADMIN-ID:&3 OFF:&4",
                                    "Load posting",custodt.customer-no,
                                    custodt.admin-id,custodt.off-cd)).
   end.
    
   /* Find agent definition */
   find first custdefn
        where custdefn.customer-no = custodt.customer-no
   no-lock no-error.
   if not available custdefn
   then do:
      if-err-log (input "ofanacus.p CUSTDEFN ",
                  input substitute ("&1&2","Customer not found CUS:",
                                    custodt.customer-no)).

      /* write in the log the customer download */
      if-list-ac (input custodt.customer-no,
                  input custodt.co-name,
                  input custodt.off-cd,
                  input {&sdc-error}).
      
      next BLK-CUS.
   end.

   if ipl-debug then if-dbg-log (input "CUSTDEFN",
                                 input substitute("&1 CUS:&2",
                                                  "Find customer def",
                                                  custodt.customer-no)).
   
   /* Find table address */
   find first address 
        where address.address-id = custdefn.address-id no-lock no-error.
   if not available address 
   then do:
      if-err-log (input "ofanacus.p ADDRESS ",
                  input substitute ("&1&2 for customer &3",
                                    "Address not found ADDRESS-ID:",
                                    custdefn.address-id,
                                    custodt.customer-no)).

      /* write in the log the customer download */
      if-list-ac (input custodt.customer-no,
                  input custodt.co-name,
                  input custodt.off-cd,
                  input {&sdc-error}).
      
      next BLK-CUS.
   end.

   if ipl-debug then if-dbg-log (input "ADDRESS",
                                 input substitute("&1 ADDRESS-ID:&2",
                                                  "Find address",
                                                  address.address-id)).
 
   /*BEGIN 6820-RW07*/
   if address.city  = "" or
      address.city = ?
   then do:
      if-err-log (input "ofanacus.p ADDRESS ",
                  input substitute ("&1&2 for customer &3",
                                    "Address city blank ADDRESS-ID:",
                                    custdefn.address-id,custodt.customer-no)).

      /* write in the log the customer download */
      if-list-ac (input custodt.customer-no,
                  input custodt.co-name,
                  input custodt.off-cd,
                  input {&sdc-error}).
      
      next BLK-CUS.
   end.
   /*END 6820-RW07*/
    
   /* Find Country */
   find first country 
        where country.cntry-cd = address.cntry-cd no-lock no-error.
   if not available country     
   then do:
      if-err-log (input "ofanacus.p COUNTRY ",
                  input substitute ("&1&2 for customer &3",
                                    "Country not found CNTRY-CD:",
                                    address.cntry-cd,
                                    custodt.customer-no)).

      /* write in the log the customer download */
      if-list-ac (input custodt.customer-no,
                  input custodt.co-name,
                  input custodt.off-cd,
                  input {&sdc-error}).
      
      next BLK-CUS.
   end.

   if ipl-debug then if-dbg-log (input "COUNTRY",
                         input substitute("&1 CNTRY-CD:&2 USE-DISTRICT:-&3",
                                                  "Find country",
                                                  country.cntry-cd,
                                                  country.use-district)).
   if country.use-district and
      address.district-cd <> "" and            /*6820-RW07*/
      address.district-cd <> ? then            /*6820-RW07*/
   do: 
      /* Find District */
      find first district
           where district.cntry-cd    = address.cntry-cd
             and district.state-cd    = address.state-cd
             and district.district-cd = address.district-cd no-lock no-error.
      if not available district
      then do:
         if-err-log (input "ofanacus.p DISTRICT ",
                     input substitute ("&1&2 &3&4 &5&6 for customer &7",
                              "District not found CNTY-CD:", address.cntry-cd,
                              " STATE-CD:", address.state-cd,
                              " DISTRICT-CD:", address.district-cd,
                              custodt.customer-no)).
 
         /* write in the log the customer download */
         if-list-ac (input custodt.customer-no,
                     input custodt.co-name,
                     input custodt.off-cd,
                     input {&sdc-error}).
         
         next BLK-CUS.
      end.


      if ipl-debug then if-dbg-log (input "DISTRICT",
                             input substitute("&1 STATE-CD:&2 DISTRICT-CD:&3",
                                              "Find district",
                                              district.state-cd,
                                              district.district-cd)).
   end.

   
   if address.state-cd <> "" and              /*6820-RW07*/
      address.state-cd <> ?                   /*6820-RW07*/
   then do:
      /* 6820-RW03 find province name */
      find first statprov
           where statprov.cntry-cd = country.cntry-cd
             and statprov.state-cd = address.state-cd no-lock no-error.
      if not available statprov
      then do:

         if-err-log (input "ofanacus.p STATPROV ",
/* 7956-RW03         input substitute ("&1&2 &3&4 for customer &5",  */
/* 7956-RW03 */      input substitute ("&1&2 &3&4 for agency &5;&6",
                              "Statprov not found CNTY-CD:", country.cntry-cd,
                              " STATE-CD:", address.state-cd,
                              custodt.customer-no,
/* 7956-RW03 */               "insert country and province codes for customer")).
 
         /* write in the log the customer download */
         if-list-ac (input custodt.customer-no,
                     input custodt.co-name,
                     input custodt.off-cd,
                     input {&sdc-error}).
      
         next BLK-CUS.
      end.

      if ipl-debug then if-dbg-log (input "STATPROV",
                                 input substitute("&1 CNTRY-CD:&2 STATE-CD:&3",
                                                  "Find statprov def",
                                                  country.cntry-cd,
                                                  address.state-cd)).
      /* 6820-RW03 END */
   end.   /*6820-RW03*/

   /* 8061 Begin  readed additional customer information for brazilian office */
   if ipl-saad-flg then 
   do:
      /* Find table addrdet */
     find addrdett where addrdett.address-id = custdefn.address-id 
                   no-lock no-error.
     if not available addrdett 
     then do:
        if-err-log (input "ofanacus.p ADDRDETT ",
                    input substitute ("&1&2 for customer &3;&4",
                                      "Address detail not found ADDRESS-ID:",
                                      custdefn.address-id,custdefn.customer-no,
                                      "insert address detail for customer")).

        /* write in the log the customer download */
         if-list-ac (input custodt.customer-no,
                     input custodt.co-name,
                     input custodt.off-cd,
                     input {&sdc-error}).
      
        next BLK-CUS.
     end.  /* not avail addrdett */
        /* Find table brcity */
     find first brcity where brcity.city-name = address.city and
                             brcity.state-cd  = address.state-cd
          no-lock no-error.
     if not available brcity 
     then do:
        if-err-log (input "ofanacus.p BRCITY ",
                    input substitute ("&1&2 for customer &3;&4",
                                      "Address city not found ADDRESS-ID:",
                                      custdefn.address-id,custdefn.customer-no,
                                      "insert brazilian city for customer")).

        /* write in the log the customer download */
         if-list-ac (input custodt.customer-no,
                     input custodt.co-name,
                     input custodt.off-cd,
                     input {&sdc-error}).
      
        next BLK-CUS.
     end. /* not avail brcity */
   end.  /* if ipl-saad-flg */  
   /* 8061 End */
   
   
   /* update custodt */
   BLK-CUS-TRN:
   do transaction:

      /******************************* 
        CHANGE GL-LOADED flag to FALSE 
        ******************************/
 
      /* Check if the record is not available or lock */
      find first b-custodt 
           where rowid(b-custodt) = rowid(custodt)
           exclusive-lock no-wait no-error.
      if not available b-custodt or locked b-custodt then
      do:
          if-err-log (input "ofanacus.p CUSTODT ",
                      input substitute ("&1&2", "LOCKED record CUS:",
                                                custodt.customer-no)).
          /* write in the log the customer download */
          if-list-ac (input custodt.customer-no,
                      input custodt.co-name,
                      input custodt.off-cd,
                      input {&sdc-error}).
          
          undo BLK-CUS-TRN, next BLK-CUS.
      end.

      assign b-custodt.gl-loaded = YES. 

      if ipl-debug then if-dbg-log (input "CUSTODT",
                                    input substitute("&1 CUS:&2",
                                                     "Update flag GL-LOADED",
                                                     b-custodt.customer-no)).
      /* relase custome */
      release b-custodt.
      
      find first b-custodt
           where rowid(b-custodt) = rowid(custodt) no-lock no-error.
      if not available b-custodt then    
      do:
          if-err-log (input "ofanacus.p CUSTODT ",
                      input substitute ("&1&2", "RELEASE record CUS:",
                                                custodt.customer-no)).

          /* write in the log the customer download */
          if-list-ac (input custodt.customer-no,
                      input custodt.co-name,
                      input custodt.off-cd,
                      input {&sdc-error}).
          
          undo BLK-CUS-TRN, next BLK-CUS.
      end.

   end. /* end BLK-CUS-TRN */
   
   
   /* create record on fiel sequential */
   vli-line-no = vli-line-no + 1.
   
   run create-body.ip(input custodt.chng-type,
                      input custodt.admin-id,
                      input custodt.customer-no,
                      input "",                       /*Consortium Code*/
                      input custodt.co-name,
                      input custodt.address-1,
                      input custodt.address-2,
                      input custodt.city,
                      input if country.use-district and
                               address.district-cd <> "" and  /*6820-RW07*/
                               address.district-cd <> ?       /*6820-RW07*/
                            then district.district-cd     /*64673*district-nm*/
                            else ".",
                      input custodt.zip-cd,
                      input if address.state-cd <> "" and     /*6820-RW10*/
                               address.state-cd <> ?  and     /*6820-RW10*/
                               available statprov 
                            then statprov.state-nm         /*6820-RW03*/ 
                            else ".",                      /*6820-RW07*/
                      input caps(country.cntry-nm),        /*TTG-48532*/
                      input "",                       /*Class*/
                      input custdefn.cust-vatcd,    
                      input ipc-of-off-cd,            /*6820-FU2*/
                      input ipc-of-loc-cd,            /*6820-FU2*/
                      input "",                       /*Payment Type*/
                      input "",                       /*Payment Terms*/
                      input custdefn.co-ctc,
                      input address.phone-1,
                      input address.phone-2,
                      input address.fax-num,
                      input address.email-addr,
                      input address.email-addr2,
                      input ipc-of-mod-tp,            /*6820-FU2*/
                      input "",  /* no valued for customer only for agent */
                      input "",  
                                           /* 8061 Begin */
                      input if ipl-saad-flg and available addrdett then
                            addrdett.street-cd else "", 
                      input if ipl-saad-flg and available addrdett then
                            addrdett.street-name else "",
                      input if ipl-saad-flg and available addrdett then
                            string(addrdett.street-num,"9999999999") else "",
                      input if ipl-saad-flg and available brcity then 
                            string(brcity.city-cd,"9999999") else "",
                      input if ipl-saad-flg and available brcity then
                            brcity.state-cd else "",
                      input if   /* ipl-saad-flg and     8061 RW01 */ 
                             available country then
                            country.cntry-cd else "",
                      input if ipl-saad-flg and available addrdett then
                            addrdett.bairro else "",
                      input if ipl-saad-flg and available addrdett then
                            addrdett.complement else "",
                      input /* if ipl-saad-flg then      8061 RW01 */
                            custdefn.tax-level-cd,
                            /* else "",                  8061 RW01 */
                      input if custdefn.cust-estadual <> ? and        /*8251*/
                               custdefn.cust-estadual <> 0            /*8251*/
                            then string(custdefn.cust-estadual)       /*8251*/
                            else "",
                      input if custdefn.cust-municipal <> ? and       /*8251*/
                               custdefn.cust-municipal <> 0           /*8251*/
                            then string(custdefn.cust-municipal)      /*8251*/
                            else "",
                      input if not ipl-saad-flg then     /*8251a*/   
                            custdefn.bank-cd    else     /*8251a*/
                            "9999",                      /*8251a*/
                            /* else "",                    8061 RW01 */ 
                      input if not ipl-saad-flg then     /*8251a*/
                            custdefn.bank-act   else     /*8251a*/
                            "9999.00000.0.000000000.0",  /*8251a*/
                            /* else "",                  8061 RW01 */
                      input /* if ipl-saad-flg then      8061 RW01 */
                            custdefn.cust-fisccd
                            /* else ""                   8061 RW01 */ 
                            ,        /* 8061 End */
                      input "",      /* 44622 beg */     
                      input "",      
                      input "",
                      input "",
                      input "",
                      input "",
                      input "",       /* 44622 end */
                      input custodt.acc-md-admin-id,      /*62635*/
                      input ipc-of-off-acc-md,            /*62635*/
                      input ipc-of-loc-acc-md).           /*62635*/
      

                      
   /* write in the log the customer download */
   if-list-ac (input custodt.customer-no,
               input custodt.co-name,
               input custodt.off-cd,
               input "").

end.   /*for each custodt*/   


if-log (input "End load CUSTODT",input 2).


return "0".

end procedure.



procedure create-body.ip.
/*--------------------------------------------------------------------------
  Purpose: create the body
  Parameters:
  Notes:
  --------------------------------------------------------------------------*/
/************************** Definitions *************************************/
define input parameter ipc-mode        as character no-undo.
define input parameter ipc-admin-id    as character no-undo.
define input parameter ipc-cust-id     as character no-undo.
define input parameter ipc-cons-cd     as character no-undo.
define input parameter ipc-name        as character no-undo.
define input parameter ipc-address-1   as character no-undo.
define input parameter ipc-address-2   as character no-undo.
define input parameter ipc-city        as character no-undo.
define input parameter ipc-district    as character no-undo.
define input parameter ipc-zip-cd      as character no-undo.
define input parameter ipc-province    as character no-undo.
define input parameter ipc-country     as character no-undo.
define input parameter ipc-class       as character no-undo.
define input parameter ipc-vat-cd      as character no-undo.
define input parameter ipc-of-off-cd   as character no-undo.
define input parameter ipc-of-loc-cd   as character no-undo.
define input parameter ipc-pmt-type    as character no-undo.
define input parameter ipc-pmt-terms   as character no-undo.
define input parameter ipc-contact     as character no-undo.
define input parameter ipc-phone-1     as character no-undo.
define input parameter ipc-phone-2     as character no-undo.
define input parameter ipc-fax         as character no-undo.
define input parameter ipc-email-addr  as character no-undo.
define input parameter ipc-email-addr2 as character no-undo.
define input parameter ipc-of-mod-tp   as character no-undo.
define input parameter ipc-direct      as character no-undo.
define input parameter ipc-of-agt-fop  as character no-undo.
define input parameter ipc-street-cd     as character no-undo. /* 8061 Begin */
define input parameter ipc-street-name   as character no-undo. 
define input parameter ipc-street-num    as character no-undo.
define input parameter ipc-city-cd       as character no-undo. 
define input parameter ipc-state-cd      as character no-undo. 
define input parameter ipc-cntry-cd      as character no-undo. 
define input parameter ipc-bairro        as character no-undo.  
define input parameter ipc-complement    as character no-undo. 
define input parameter ipc-tax-level-cd  as character no-undo. 
define input parameter ipc-estadual      as character no-undo. 
define input parameter ipc-municipal     as character no-undo. 
define input parameter ipc-bank-cd       as character no-undo.  
define input parameter ipc-bankacct      as character no-undo.   
define input parameter ipc-agt-fisccd    as character no-undo. /* 8061 End */
define input parameter ipc-bank-name     as character no-undo. /* 44622 beg */ 
define input parameter ipc-bic-cd        as character no-undo.
define input parameter ipc-aba-cd        as character no-undo.
define input parameter ipc-currcy-cd     as character no-undo. 
define input parameter ipc-iban-cd       as character no-undo. 
define input parameter ipc-is-supplier   as character no-undo.
define input parameter ipc-expiry-dt     as character no-undo. /* 44622 end */
define input parameter ipc-acc-md-admin-id as char    no-undo. /*62635*/
define input parameter ipc-of-off-acc-md as character no-undo. /*62635*/
define input parameter ipc-of-loc-acc-md as character no-undo. /*62635*/


if ipl-debug then if-dbg-log (input "",
                              input substitute("&1 ADMIN-ID:&2",
                                               "Write sequential file",
                                               ipc-admin-id)).

/* 6820-RW02 BEGIN setup defualt value */
if ipc-address-1 = "" or ipc-address-1 = ? 
then ipc-address-1 = ".".

if ipc-province = "" or ipc-province = ?
then ipc-province = ".".

if ipc-zip-cd = "" or ipc-zip-cd = ?
then ipc-zip-cd = ".".
/* 6820-RW02 END */

if ipc-district = "" or ipc-district = ?            /*6820-RW07*/
then ipc-district = ".".                            /*6820-RW07*/

 
put stream of-export unformatted
   {&sdc-rec-cus}          {&sdc-sepa}  
   trim(ipc-mode)          {&sdc-sepa}
   trim(ipc-admin-id)      {&sdc-sepa}
   trim(ipc-cust-id)       {&sdc-sepa}
   trim(ipc-cons-cd)       {&sdc-sepa}
   trim(ipc-name)          {&sdc-sepa}
   {&sdc-organiz}          {&sdc-sepa}
   {&sdc-flag-y}           {&sdc-sepa}
   trim(ipc-address-1)     {&sdc-sepa}
   trim(ipc-address-2)     {&sdc-sepa}
   trim(ipc-city)          {&sdc-sepa}
   trim(ipc-district)      {&sdc-sepa}
   trim(ipc-zip-cd)        {&sdc-sepa}
   trim(ipc-province)      {&sdc-sepa}
   trim(ipc-country)       {&sdc-sepa}
   trim(ipc-class)         {&sdc-sepa}
   trim(ipc-vat-cd)        {&sdc-sepa}
   trim(ipc-of-off-cd)     {&sdc-sepa}
   trim(ipc-of-loc-cd)     {&sdc-sepa}  
   trim(ipc-pmt-type)      {&sdc-sepa}
   trim(ipc-pmt-terms)     {&sdc-sepa}
   trim(ipc-contact)       {&sdc-sepa}
   trim(ipc-phone-1)       {&sdc-sepa}
   trim(ipc-phone-2)       {&sdc-sepa}
   trim(ipc-fax)           {&sdc-sepa}
   trim(ipc-email-addr)    {&sdc-sepa}
   trim(ipc-email-addr2)   {&sdc-sepa}
   trim(ipc-of-mod-tp)     {&sdc-sepa}
   trim(ipc-direct)        {&sdc-sepa}
   trim(ipc-of-agt-fop)    {&sdc-sepa}
   trim(ipc-street-cd)     {&sdc-sepa}         /* 8061 Begin */
   trim(ipc-street-name)   {&sdc-sepa}
   trim(ipc-street-num)    {&sdc-sepa}
   trim(ipc-city-cd)       {&sdc-sepa}
   trim(ipc-state-cd)      {&sdc-sepa}
   trim(ipc-cntry-cd)      {&sdc-sepa}
   trim(ipc-bairro)        {&sdc-sepa}
   trim(ipc-complement)    {&sdc-sepa}
   trim(ipc-tax-level-cd)  {&sdc-sepa}
   trim(ipc-estadual)      {&sdc-sepa}
   trim(ipc-municipal)     {&sdc-sepa}
   trim(ipc-bank-cd)       {&sdc-sepa}
   trim(ipc-bankacct)      {&sdc-sepa}
   trim(ipc-agt-fisccd)    {&sdc-sepa}         /* 8061 End */
   trim(ipc-bank-name)     {&sdc-sepa}         /* 44622 beg */
   trim(ipc-bic-cd)        {&sdc-sepa}
   trim(ipc-aba-cd)        {&sdc-sepa}
   trim(ipc-currcy-cd)     {&sdc-sepa}
   trim(ipc-iban-cd)       {&sdc-sepa}         
   trim(ipc-is-supplier)   {&sdc-sepa}
   trim(ipc-expiry-dt)     {&sdc-sepa}         /* 44622 end */
   skip.

  
/*BEGIN 62635*/
if vll-opn-exp-acc-md and                                      /*63971-B*/
   ipc-acc-md-admin-id <> "" and
   ipc-acc-md-admin-id <> ? then
do:


   if num-entries(ipc-acc-md-admin-id,"--")>=3                 /*63971-B*/
   then ipc-acc-md-admin-id =                                  /*63971-B*/
         replace(ipc-acc-md-admin-id,"--",vlc-acc-md).         /*63971-B*/


   vli-line-no-acc-md = vli-line-no-acc-md + 1.

   put stream of-exp-accmd unformatted
   {&sdc-rec-cus}          {&sdc-sepa}  
   trim(ipc-mode)          {&sdc-sepa}
   trim(ipc-acc-md-admin-id) {&sdc-sepa}
   trim(ipc-cust-id)       {&sdc-sepa}
   trim(ipc-cons-cd)       {&sdc-sepa}
   trim(ipc-name)          {&sdc-sepa}
   {&sdc-organiz}          {&sdc-sepa}
   {&sdc-flag-y}           {&sdc-sepa}
   trim(ipc-address-1)     {&sdc-sepa}
   trim(ipc-address-2)     {&sdc-sepa}
   trim(ipc-city)          {&sdc-sepa}
   trim(ipc-district)      {&sdc-sepa}
   trim(ipc-zip-cd)        {&sdc-sepa}
   trim(ipc-province)      {&sdc-sepa}
   trim(ipc-country)       {&sdc-sepa}
   trim(ipc-class)         {&sdc-sepa}
   trim(ipc-vat-cd)        {&sdc-sepa}
   trim(ipc-of-off-acc-md) {&sdc-sepa}
   trim(ipc-of-loc-acc-md) {&sdc-sepa}  
   trim(ipc-pmt-type)      {&sdc-sepa}
   trim(ipc-pmt-terms)     {&sdc-sepa}
   trim(ipc-contact)       {&sdc-sepa}
   trim(ipc-phone-1)       {&sdc-sepa}
   trim(ipc-phone-2)       {&sdc-sepa}
   trim(ipc-fax)           {&sdc-sepa}
   trim(ipc-email-addr)    {&sdc-sepa}
   trim(ipc-email-addr2)   {&sdc-sepa}
   trim(ipc-of-mod-tp)     {&sdc-sepa}
   trim(ipc-direct)        {&sdc-sepa}
   trim(ipc-of-agt-fop)    {&sdc-sepa}
   trim(ipc-street-cd)     {&sdc-sepa}
   trim(ipc-street-name)   {&sdc-sepa}
   trim(ipc-street-num)    {&sdc-sepa}
   trim(ipc-city-cd)       {&sdc-sepa}
   trim(ipc-state-cd)      {&sdc-sepa}
   trim(ipc-cntry-cd)      {&sdc-sepa}
   trim(ipc-bairro)        {&sdc-sepa}
   trim(ipc-complement)    {&sdc-sepa}
   trim(ipc-tax-level-cd)  {&sdc-sepa}
   trim(ipc-estadual)      {&sdc-sepa}
   trim(ipc-municipal)     {&sdc-sepa}
   trim(ipc-bank-cd)       {&sdc-sepa}
   trim(ipc-bankacct)      {&sdc-sepa}
   trim(ipc-agt-fisccd)    {&sdc-sepa}
   trim(ipc-bank-name)     {&sdc-sepa}
   trim(ipc-bic-cd)        {&sdc-sepa}
   trim(ipc-aba-cd)        {&sdc-sepa}
   trim(ipc-currcy-cd)     {&sdc-sepa}
   trim(ipc-iban-cd)       {&sdc-sepa}         
   trim(ipc-is-supplier)   {&sdc-sepa}
   trim(ipc-expiry-dt)     {&sdc-sepa}
   skip.

end.
/*END 63635*/
  
  
return "0".

end procedure.



/* 6820-FU2 BEGIN load the temp table */
procedure load-tt.ip.
/*--------------------------------------------------------------------------
  Purpose: create the temp table   Parameters:
  Notes:
  --------------------------------------------------------------------------*/
/************************** Definitions *************************************/

if-log (input "Start load temp table office ",input 0).
 
assign vlc-acc-md = ""                               /*63971-B*/
       vlc-dload-dir = "".                           /*63971-B*/

for each tt-office-dir no-lock                    /* 8060 */
      by tt-office-dir.parent-cd                  /* 8060 */
      by tt-office-dir.off-cd :                   /* 8060 */   

  if tt-office-dir.of-dload-dir <> "" and                     /*63971-B*/
     tt-office-dir.of-dload-dir <> ?                          /*63971-B*/
  then assign vlc-acc-md = tt-office-dir.acc-md               /*63971-B*/
              vlc-dload-dir = tt-office-dir.of-dload-dir.     /*63971-B*/          

/* load the office with the oracle office and the 
   national / regional national office */
  BLK-OFACCDTL:
  for each ofaccdtl no-lock
      where ofaccdtl.off-cd  = tt-office-dir.off-cd :     /* 8060 */

    if not can-find(first agentdt
                    where agentdt.off-cd = ofaccdtl.off-cd
                      and agentdt.gl-loaded = NO ) 
    and
        not can-find(first custodt
                     where custodt.off-cd = ofaccdtl.off-cd
                       and custodt.gl-loaded = NO )
    then next BLK-OFACCDTL.

    create tt-off.

    assign tt-off.off-cd = ofaccdtl.off-cd
           tt-off.of-off-cd = ofaccdtl.of-off-cd
           tt-off.of-loc-cd = ofaccdtl.of-loc-cd
           tt-off.of-mod-tp = ofaccdtl.of-mod-tp
           tt-off.of-dsec-dir = ofaccdtl.of-dsec-dir         /* 38554 */
           tt-off.of-dpmt-dir = ofaccdtl.of-dpmt-dir.        /* 38554 */
      
    /* load the nationa / ragional nation office */
    if ofaccdtl.of-off-tp <> "RG" 
    then tt-off.off-nat = ofaccdtl.off-cd.
    else do:
       /* 8060 Begin - removed find on the office table because the parent  
        *      office should be stored into the input table tt-office-dir 
        
        * /* find the national / nationl regional */
        * find first office where office.off-cd = ofaccdtl.off-cd 
        *                   no-lock no-error.
        * if not available office then
        * do:
        *
        *  if-err-log (input "ofanacus.p OFFICE ",
        *              input substitute ("&1&2", "Not found office OFF-CD:",
        *                                        ofaccdtl.off-cd)).
        *  return "-1".
        * end.
        * 
        * tt-off.off-nat = office.parent-cd.
        * 8060 End removed block */ 
        
        tt-off.off-nat = tt-office-dir.parent-cd.   /* 8060 */
    end.
  end. /* BLK-OFACCDTL */ 
end.   /* each tt-office-dir */                         /* 8060 */
   
if-log (input "End load temp table office ",input 0).

return "0".

end procedure.
/* 6820-FU2 END */

/*BEGIN 8197*/

procedure check-cnsrt.ip.
/*--------------------------------------------------------------------------
  Purpose: for all consortium active at date verify when the active 
           consortium code is different from the con-code stored into 
           agentdt table then updated agentdt table and flag the agency 
           for the downloaded. 
  Notes:
 
           today             today + 1

             TTG-OF BRA                     TTG-OF
             ----|-------------|------------|--------->
time line    H 22.00       H 00.00      H 00.20
 
The report will write a record on the procdt table 
in order to track its last running date.
 --------------------------------------------------------------------------*/
 
/************************** Definitions *************************************/
define variable vld-today            as date                   no-undo.
define variable vld-proc-dt          as date                   no-undo.
define variable vld-run-dt           as date                   no-undo.
define variable vli-result           as inte                   no-undo.
define variable vlc-end-time         as char                   no-undo.
define variable vlc-run-time         as char                   no-undo.

/* ************************ Main procedure logic ************************** */

   
   if-log (input "Start check CONSORTIUM dowmload ",input 0).
   
   /* write in the log the agency/consortium download */
   if-list-ac (input "Agent id",
               input "Consortium Code",
               input "Start Dt",
               input "Error").


   /*If the report is run between 23:00:00 and 23:59:59      *
    *must be download the consortium of tomorrow,            *
    *so with st-date > prod-dt + 1 and st-date <= today + 1. *
    *If the report is run between 00:00:00 and 22:59:59      *
    *must be considered the consortium of today,             *
    *so with st-date > prodc-dt and st-date <= today         *
    *and the procdt must be updated with today - 1.          */

   find first procdt
        where procdt.proc-name = "AGTCON"
   no-lock no-error.
   if available procdt
   then vld-proc-dt = procdt.proc-dt.
   else vld-proc-dt = today.
   
   
   if vlc-run-time >= "23:00:00" and 
      vlc-run-time <= "23:59:59"
   then 
      assign vld-today   = today + 1
             vld-run-dt  = today
             vld-proc-dt = vld-proc-dt + 2.
   else 
      assign vld-today   = today
             vld-run-dt  = today - 1
             vld-proc-dt = vld-proc-dt + 1.
             

   run full-in-date-range (input temp-table tt-range-date:handle,
                           input vld-proc-dt,
                           input vld-today,
                           input "00:00:00",
                           input "24:00:00").

   CHCK-BLK:
   for each tt-range-date,
       each agtcnsrt 
      where agtcnsrt.st-date = tt-range-date.fdate 
   no-lock:
   
      if agtcnsrt.st-date > today
      then next CHCK-BLK.
      
      /*Check if the consortium is expired*/
      if agtcnsrt.st-date < vld-today and
         agtcnsrt.en-date < vld-today 
      then next CHCK-BLK.

      
      /*Check if the consortiums are different.*/
      if can-find(first agentdt 
                  where agentdt.agent-id = agtcnsrt.agent-id 
                    and agentdt.con-cd  <> agtcnsrt.con-cd)
      then do:
         
         do transaction:
            {tryfetch.i
             &FILE    = "agentdt"
             &CLAUSE1 = "agentdt.agent-id = agtcnsrt.agent-id"
             &LOCK    = "exclusive-lock"
             &ITER    = "3"}
                               
            /*The table agentdt can not be exist, for example *
             *for the agency with class "E".                  */
            if available agentdt
            then do:
               if agentdt.gl-loaded = YES                        /*8197-RW01*/
               then assign agentdt.con-cd    = agtcnsrt.con-cd
                           agentdt.gl-loaded = no
                           agentdt.chng-type = "U".              /*8197-RW01*/
               else agentdt.con-cd = agtcnsrt.con-cd.            /*8197-RW01*/
            end.
                        
            /*Release record*/
            release agentdt.
            find first agentdt 
                 where agentdt.agent-id = agtcnsrt.agent-id
            no-lock no-error.
            
         end.  /*transaction*/

         /* write in the log the agency/consortium download */
         if-list-ac (input agtcnsrt.agent-id,
                     input agtcnsrt.con-cd,
                     input string(agtcnsrt.st-date,"99/99/99"),
                     input "").

      end.  /*if available agentdt*/
      
   end.  /*CHCK-BLK for each*/
   
   if not can-find(first procdt                                   /*8197-RW02*/
                   where procdt.proc-name = "AGTCON"              /*8197-RW02*/
                     and procdt.proc-dt   = vld-run-dt)           /*8197-RW02*/
   then do:                                                       /*8197-RW02*/
   
      /* write procdt */
      run creaelab2.p(input "AGTCON",
                      input vld-run-dt,
                      input "0000",
                      output vli-result).

      if vli-result > 0 
      then do:
         /* write in the log the consortium download */
         if-list-ac (input "",
                     input "",
                     input "",
                     input substitute("Error on creaelab2.p: &1", vli-result)).
         return.
      end.
   end.

   if-log (input "End check CONSORTIUM dowmload ",input 0).

   return "0".

end procedure.
/*END 8197*/     
 

   
/* End ofanacus.p */
