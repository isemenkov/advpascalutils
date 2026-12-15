program advpascalutilstestcase;

{$mode objfpc}{$H+}

uses
  Classes, consoletestrunner, testcase_actionmanager, testcase_eventmanager;

var
  App : TTestRunner;

begin
  DefaultFormat := fPlain;
  DefaultRunAllTests := True;
  App := TTestRunner.Create(nil);
  App.Initialize;
  App.Title := 'AdvPascalUtils unit tests';
  App.Run;
  App.Free;
end.
