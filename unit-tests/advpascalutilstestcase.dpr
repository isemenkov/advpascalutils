program advpascalutilstestcase;

{$IFDEF CONSOLE_TESTRUNNER}
{$APPTYPE CONSOLE}
{$ENDIF}

uses
  DUnitTestRunner,
  advutils.action in '..\source\advutils.action.pas',
  advutils.event in '..\source\advutils.event.pas',
  testhelpers in '..\unit-tests\src\testhelpers.pas',
  testcase_actionmanager in '..\unit-tests\src\testcase_actionmanager.pas',
  testcase_eventmanager in '..\unit-tests\src\testcase_eventmanager.pas';

{$R *.RES}

begin
  ReportMemoryLeaksOnShutdown := True;
  DUnitTestRunner.RunRegisteredTests;
end.