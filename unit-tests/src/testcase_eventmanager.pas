(******************************************************************************)
(*                               AdvPascalUtils                               *)
(*          delphi and object pascal library of utils data structures         *)
(*                                                                            *)
(* Copyright (c) 2021                                       Ivan Semenkov     *)
(* https://github.com/isemenkov/advpascalutils              ivan@semenkov.pro *)
(*                                                          Ukraine           *)
(******************************************************************************)
(*                                                                            *)
(* Permission is hereby  granted, free of  charge, to any  person obtaining a *)
(* copy of this software and associated documentation files (the "Software"), *)
(* to deal in the Software without  restriction, including without limitation *)
(* the rights  to use, copy,  modify, merge, publish, distribute, sublicense, *)
(* and/or  sell copies of  the Software,  and to permit  persons to  whom the *)
(* Software  is  furnished  to  do so, subject  to the following  conditions: *)
(*                                                                            *)
(* The above copyright notice and this permission notice shall be included in *)
(* all copies or substantial portions of the Software.                        *)
(*                                                                            *)
(* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR *)
(* IMPLIED, INCLUDING BUT NOT  LIMITED TO THE WARRANTIES  OF MERCHANTABILITY, *)
(* FITNESS FOR A  PARTICULAR PURPOSE AND  NONINFRINGEMENT. IN NO  EVENT SHALL *)
(* THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER *)
(* LIABILITY,  WHETHER IN AN ACTION OF  CONTRACT, TORT OR  OTHERWISE, ARISING *)
(* FROM,  OUT OF OR  IN  CONNECTION WITH THE  SOFTWARE OR  THE  USE  OR OTHER *)
(* DEALINGS IN THE SOFTWARE.                                                  *)
(*                                                                            *)

unit testcase_eventmanager;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}

interface

uses
  Classes, SysUtils, advutils.event, utils.any, testhelpers
  {$IFDEF FPC}, fpcunit, testregistry{$ELSE}, TestFramework{$ENDIF};

type
  TEventManagerTestCase = class(TLeakCheckTestCase)
  public
    procedure SetUp; override;
    procedure TearDown; override;

    procedure ActionNotify(AData : TAnyValue);
    procedure SecondNotify(AData : TAnyValue);
    procedure UnsubscribeSelfNotify(AData : TAnyValue);
    procedure SubscribeMoreNotify(AData : TAnyValue);
    procedure RunNestedNotify(AData : TAnyValue);
  published
    procedure RunNonExistsEvent_ReturnFalse;
    procedure RunEvent_ReturnTrue;
    procedure RunEvent_NilData_ReturnTrue;
    procedure RunEvent_MultipleSubscribers_CalledInOrder;
    procedure RunEvent_OtherEvent_NotCalled;
    procedure RunEvent_MaxEventID_ReturnTrue;
    procedure RunEvent_ManyEvents_ReturnTrue;
    procedure Unsubscribe_RemovesCallback;
    procedure Unsubscribe_NotSubscribed_ReturnFalse;
    procedure Unsubscribe_KeepsOtherCallbacks;
    procedure Unsubscribe_DuringRun_IsSafe;
    procedure Subscribe_DuringRun_CalledOnNextRun;
    procedure Subscribe_NilCallback_RaiseException;
    procedure RunEvent_Nested_ReturnTrue;
    procedure Destroy_WithSubscribers_FreesMemory;
  private
    FEventManager : TEventManager;
    FSubscribeValue : TAnyValue;
    FLog : String;
    FCalls : Integer;
  end;

implementation

procedure TEventManagerTestCase.SetUp;
begin
  inherited SetUp;
  FEventManager := TEventManager.Create;
  FSubscribeValue := NoneValue;
  FLog := '';
  FCalls := 0;
end;

procedure TEventManagerTestCase.TearDown;
begin
  FreeAndNil(FEventManager);
  FLog := '';
  inherited TearDown;
end;

procedure TEventManagerTestCase.ActionNotify(AData : TAnyValue);
begin
  FSubscribeValue := AData;
  FLog := FLog + 'A';
  Inc(FCalls);
end;

procedure TEventManagerTestCase.SecondNotify(AData : TAnyValue);
begin
  FLog := FLog + 'B';
end;

procedure TEventManagerTestCase.UnsubscribeSelfNotify(AData : TAnyValue);
begin
  FLog := FLog + 'U';
  FEventManager.Unsubscribe(0, {$IFDEF FPC}@{$ENDIF}UnsubscribeSelfNotify);
end;

procedure TEventManagerTestCase.SubscribeMoreNotify(AData : TAnyValue);
begin
  FLog := FLog + 'S';
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}SecondNotify);
end;

procedure TEventManagerTestCase.RunNestedNotify(AData : TAnyValue);
begin
  FLog := FLog + 'N';
  FEventManager.Run(1, AData);
end;

procedure TEventManagerTestCase.RunNonExistsEvent_ReturnFalse;
begin
  AssertFalse(FEventManager.Run(0, nil));
  AssertFalse(FEventManager.HasSubscribers(0));
end;

procedure TEventManagerTestCase.RunEvent_ReturnTrue;
var
  Data : TStringValue;
begin
  Data := TStringValue.Create('Its works!');
  try
    FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
    AssertTrue(FEventManager.Run(0, Data));
    AssertTrue(FSubscribeValue = Data);
    AssertEquals('Its works!', TStringValue(FSubscribeValue).Value);
  finally
    Data.Free;
  end;
end;

procedure TEventManagerTestCase.RunEvent_NilData_ReturnTrue;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FEventManager.Run(0));
  AssertTrue(FSubscribeValue = nil);
end;

procedure TEventManagerTestCase.RunEvent_MultipleSubscribers_CalledInOrder;
begin
  FEventManager.Subscribe(5, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FEventManager.Subscribe(5, {$IFDEF FPC}@{$ENDIF}SecondNotify);
  FEventManager.Subscribe(5, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FEventManager.Run(5));
  AssertEquals('ABA', FLog);
end;

procedure TEventManagerTestCase.RunEvent_OtherEvent_NotCalled;
begin
  FEventManager.Subscribe(1, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertFalse(FEventManager.Run(2));
  AssertEquals(0, FCalls);
end;

procedure TEventManagerTestCase.RunEvent_MaxEventID_ReturnTrue;
begin
  FEventManager.Subscribe(High(TEventID), {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FEventManager.Run(High(TEventID)));
  AssertFalse(FEventManager.Run(0));
  AssertEquals(1, FCalls);
end;

procedure TEventManagerTestCase.RunEvent_ManyEvents_ReturnTrue;
var
  i : Integer;
begin
  for i := 0 to 999 do
    FEventManager.Subscribe(TEventID(i * 7919), 
      {$IFDEF FPC}@{$ENDIF}ActionNotify);
  for i := 0 to 999 do
    AssertTrue(FEventManager.Run(TEventID(i * 7919)));
  AssertEquals(1000, FCalls);
end;

procedure TEventManagerTestCase.Unsubscribe_RemovesCallback;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FEventManager.Unsubscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify));
  AssertFalse(FEventManager.HasSubscribers(0));
  AssertFalse(FEventManager.Run(0));
  AssertEquals(0, FCalls);
end;

procedure TEventManagerTestCase.Unsubscribe_NotSubscribed_ReturnFalse;
begin
  AssertFalse(FEventManager.Unsubscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify));
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}SecondNotify);
  AssertFalse(FEventManager.Unsubscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify));
  AssertFalse(FEventManager.Unsubscribe(1, {$IFDEF FPC}@{$ENDIF}SecondNotify));
end;

procedure TEventManagerTestCase.Unsubscribe_KeepsOtherCallbacks;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}SecondNotify);
  AssertTrue(FEventManager.Unsubscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify));
  AssertTrue(FEventManager.Run(0));
  AssertEquals('B', FLog);
end;

procedure TEventManagerTestCase.Unsubscribe_DuringRun_IsSafe;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}UnsubscribeSelfNotify);
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}SecondNotify);
  AssertTrue(FEventManager.Run(0));
  AssertEquals('AUB', FLog);
  AssertTrue(FEventManager.Run(0));
  AssertEquals('AUBAB', FLog);
end;

procedure TEventManagerTestCase.Subscribe_DuringRun_CalledOnNextRun;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}SubscribeMoreNotify);
  AssertTrue(FEventManager.Run(0));
  AssertEquals('S', FLog);
  AssertTrue(FEventManager.Run(0));
  AssertEquals('SSB', FLog);
end;

procedure TEventManagerTestCase.Subscribe_NilCallback_RaiseException;
var
  Raised : Boolean;
begin
  Raised := False;
  try
    FEventManager.Subscribe(0, nil);
  except
    on E : EArgumentException do
      Raised := True;
  end;
  AssertTrue(Raised);
  AssertFalse(FEventManager.HasSubscribers(0));
end;

procedure TEventManagerTestCase.RunEvent_Nested_ReturnTrue;
begin
  FEventManager.Subscribe(0, {$IFDEF FPC}@{$ENDIF}RunNestedNotify);
  FEventManager.Subscribe(1, {$IFDEF FPC}@{$ENDIF}SecondNotify);
  AssertTrue(FEventManager.Run(0));
  AssertEquals('NB', FLog);
end;

procedure TEventManagerTestCase.Destroy_WithSubscribers_FreesMemory;
var
  i : Integer;
begin
  for i := 0 to 99 do
    FEventManager.Subscribe(TEventID(i mod 10), 
      {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FreeAndNil(FEventManager);
  AssertTrue(FEventManager = nil);
end;

initialization
  RegisterTest(
    'TEventManager',
    TEventManagerTestCase{$IFNDEF FPC}.Suite{$ENDIF}
  );
end.
