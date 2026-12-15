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

unit testcase_actionmanager;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}

interface

uses
  Classes, SysUtils, advutils.action, utils.any, testhelpers
  {$IFDEF FPC}, fpcunit, testregistry{$ELSE}, TestFramework{$ENDIF};

type
  TActionManagerTestCase = class(TLeakCheckTestCase)
  public
    type
      TRunHook = procedure (AAction : TAction) of object;

      TTestAction = class(TAction)
      public
        constructor Create(ActionID : TActionID; ARunStrategy :
          TRunStrategy.TStrategy; AFreezeStrategy : TFreezeStrategy.TStrategy;
          ATestCase : TActionManagerTestCase = nil; AHook : TRunHook = nil);
        destructor Destroy; override;
      protected
        procedure RunAction ({%H-}AData : TAnyValue); override;
      private
        FRunsCount : Cardinal;
        FTestCase : TActionManagerTestCase;
        FHook : TRunHook;
      public
        property Runs : Cardinal read FRunsCount;
      end;

      TFreezeAfterRun = class(TRunStrategy.TStrategy)
      public
        function After : TActionState; override;
      end;

      TBrokenRun = class(TRunStrategy.TStrategy)
      public
        function After : TActionState; override;
      end;
  public
    procedure SetUp; override;
    procedure TearDown; override;

    function NewAction(ActionID : TActionID; ARunStrategy :
      TRunStrategy.TStrategy; AFreezeStrategy : TFreezeStrategy.TStrategy;
      AHook : TRunHook = nil) : TTestAction;

    procedure ActionNotify(AData : TAnyValue; AdditionalData : TAnyValue);
    procedure LogNotify(AData : TAnyValue; AdditionalData : TAnyValue);
    procedure UnsubscribeSelfNotify(AData : TAnyValue;
      AdditionalData : TAnyValue);
    procedure RunAgainNotify(AData : TAnyValue; AdditionalData : TAnyValue);

    procedure RunSelfHook(AAction : TAction);
    procedure ReplaceSelfHook(AAction : TAction);
    procedure UnregisterSelfHook(AAction : TAction);
    procedure ReregisterSelfHook(AAction : TAction);
    procedure RaiseHook(AAction : TAction);
  published
    procedure RunNonExistsAction_ReturnFalse;

    procedure RegisterAction_ReturnTrue;
    procedure RunAction_Normal_ReturnTrue;
    procedure RegisterAndRunAction_Normal_ReturnTrue;
    procedure RunActionMultiple_Normal_ReturnTrue;
    procedure RunAction_Normal_Freeze_ReturnFalse;
    procedure RunAction_Normal_UnFreeze_ReturnTrue;
    procedure RunAction_Normal_FreezeReset_ReturnTrue;
    procedure RunAction_Normal_IsFreeze_ReturnTrue;
    procedure RunAction_Normal_SubscribeRun_ReturnTrue;

    procedure RunAction_Once_ReturnTrue;
    procedure RunAction_Once_SubscribeDelete_ReturnTrue;

    procedure RunAction_Times_ReturnTrue;
    procedure RunAction_TimesOne_RunsOnce;
    procedure RunAction_TimesZero_RunsOnce;

    procedure RunAction_Normal_FreezeNone_ReturnTrue;

    procedure RunAction_Normal_FreezeTimes_ReturnTrue;
    procedure FreezeTimes_UnFreezeMoreThanFreeze_StaysUnfrozen;

    procedure Destroy_FreesRegisteredActions;
    procedure Register_SameID_FreesPreviousAction;
    procedure Register_SameActionTwice_KeepsAction;
    procedure Register_Nil_RaiseException;
    procedure Unregister_FreesActionAndNotifiesDelete;
    procedure Unregister_NonExists_ReturnFalse;
    procedure Create_NilStrategies_UseDefaults;
    procedure Run_MaxActionID_ReturnTrue;
    procedure Run_ManyActions_ReturnTrue;

    procedure Subscribe_Freeze_NotifiedOnStateChange;
    procedure Subscribe_UnFreeze_NotifiedOnStateChange;
    procedure Subscribe_FreezeReset_NotifiesUnFreeze;
    procedure Subscribe_Any_ReceivesEveryState;
    procedure Subscribe_OtherAction_NotNotified;
    procedure Subscribe_BeforeRegister_Notified;
    procedure Subscribe_NilCallback_RaiseException;
    procedure Subscribe_AdditionalData_FreedWithManager;
    procedure Unsubscribe_RemovesSubscription;
    procedure Unsubscribe_NotSubscribed_ReturnFalse;
    procedure Unsubscribe_DuringNotify_IsSafe;

    procedure RunStrategy_Freeze_FreezesAction;
    procedure RunStrategy_Any_RaiseException;

    procedure RunAction_RunsItselfRecursively_ReturnFalse;
    procedure RunAction_ReplacesItself_NoUseAfterFree;
    procedure RunAction_UnregistersItself_NoUseAfterFree;
    procedure RunAction_ReregistersItself_KeepsAction;
    procedure RunAction_Raises_KeepsAction;
    procedure RunOnce_SubscriberRunsAgain_NoDoubleFree;
  private
    FActionManager : TActionManager;
    FSubscribeValue : TAnyValue;
    FSuscribeAdditionalValue : TAnyValue;
    FLog : String;
    FRuns : Integer;
    FDestroyed : Integer;
    FNotifies : Integer;
  end;

implementation

{ TActionManagerTestCase.TTestAction }

constructor TActionManagerTestCase.TTestAction.Create(ActionID :
  TActionID; ARunStrategy : TRunStrategy.TStrategy; AFreezeStrategy :
  TFreezeStrategy.TStrategy; ATestCase : TActionManagerTestCase;
  AHook : TRunHook);
begin
  inherited Create(ActionID, ARunStrategy, AFreezeStrategy);
  FRunsCount := 0;
  FTestCase := ATestCase;
  FHook := AHook;
end;

destructor TActionManagerTestCase.TTestAction.Destroy;
begin
  if FTestCase <> nil then
    Inc(FTestCase.FDestroyed);
  inherited Destroy;
end;

procedure TActionManagerTestCase.TTestAction.RunAction (AData : TAnyValue);
begin
  Inc(FRunsCount);
  if FTestCase <> nil then
    Inc(FTestCase.FRuns);
  if Assigned(FHook) then
    FHook(Self);
end;

{ TActionManagerTestCase.TFreezeAfterRun }

function TActionManagerTestCase.TFreezeAfterRun.After : TActionState;
begin
  Result := ACTION_FREEZE;
end;

{ TActionManagerTestCase.TBrokenRun }

function TActionManagerTestCase.TBrokenRun.After : TActionState;
begin
  Result := ACTION_ANY;
end;

{ TActionManagerTestCase }

procedure TActionManagerTestCase.SetUp;
begin
  inherited SetUp;
  FActionManager := TActionManager.Create;
  FSubscribeValue := NoneValue;
  FSuscribeAdditionalValue := NoneValue;
  FLog := '';
  FRuns := 0;
  FDestroyed := 0;
  FNotifies := 0;
end;

procedure TActionManagerTestCase.TearDown;
begin
  FreeAndNil(FActionManager);
  FLog := '';
  inherited TearDown;
end;

function TActionManagerTestCase.NewAction(ActionID : TActionID; ARunStrategy :
  TRunStrategy.TStrategy; AFreezeStrategy : TFreezeStrategy.TStrategy;
  AHook : TRunHook) : TTestAction;
begin
  Result := TTestAction.Create(ActionID, ARunStrategy, AFreezeStrategy, Self,
    AHook);
end;

procedure TActionManagerTestCase.ActionNotify(AData : TAnyValue;
  AdditionalData : TAnyValue);
begin
  FSubscribeValue := AData;
  FSuscribeAdditionalValue := AdditionalData;
  Inc(FNotifies);
end;

procedure TActionManagerTestCase.LogNotify(AData : TAnyValue;
  AdditionalData : TAnyValue);
begin
  FLog := FLog + TStringValue(AdditionalData).Value + ';';
end;

procedure TActionManagerTestCase.UnsubscribeSelfNotify(AData : TAnyValue;
  AdditionalData : TAnyValue);
begin
  FActionManager.Unsubscribe(0, ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}UnsubscribeSelfNotify);
  FLog := FLog + TStringValue(AdditionalData).Value + ';';
end;

procedure TActionManagerTestCase.RunAgainNotify(AData : TAnyValue;
  AdditionalData : TAnyValue);
begin
  FActionManager.Run(0, AData);
  FLog := FLog + 'again;';
end;

procedure TActionManagerTestCase.RunSelfHook(AAction : TAction);
begin
  AssertFalse(FActionManager.Run(AAction.ID));
end;

procedure TActionManagerTestCase.ReplaceSelfHook(AAction : TAction);
begin
  FActionManager.Register(NewAction(AAction.ID, nil, nil));
end;

procedure TActionManagerTestCase.UnregisterSelfHook(AAction : TAction);
begin
  AssertTrue(FActionManager.Unregister(AAction.ID));
end;

procedure TActionManagerTestCase.ReregisterSelfHook(AAction : TAction);
begin
  if FActionManager.Unregister(AAction.ID) then
    FActionManager.Register(AAction);
end;

procedure TActionManagerTestCase.RaiseHook(AAction : TAction);
begin
  raise EInOutError.Create('action failed');
end;

procedure TActionManagerTestCase.RunNonExistsAction_ReturnFalse;
var
  Data : TIntegerValue;
begin
  Data := TIntegerValue.Create(0);
  try
    AssertFalse(FActionManager.Run(0, Data));
    AssertFalse(FActionManager.IsFreeze(0));
    FActionManager.Freeze(0);
    FActionManager.UnFreeze(0);
    FActionManager.FreezeReset(0);
  finally
    Data.Free;
  end;
end;

procedure TActionManagerTestCase.RegisterAction_ReturnTrue;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create));

  AssertTrue(FActionManager.IsRegistered(0));
  AssertFalse(FActionManager.IsRegistered(1));
end;

procedure TActionManagerTestCase.RunAction_Normal_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  FActionManager.Register(Action);

  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.RegisterAndRunAction_Normal_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  AssertTrue(FActionManager.Run(Action));
  AssertEquals(1, Action.Runs);
  AssertTrue(FActionManager.IsRegistered(0));
end;

procedure TActionManagerTestCase.RunActionMultiple_Normal_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  FActionManager.Register(Action);

  AssertTrue(FActionManager.Run(0));
  AssertTrue(FActionManager.Run(0));
  AssertTrue(FActionManager.Run(0));

  AssertEquals(3, Action.Runs);
end;

procedure TActionManagerTestCase.RunAction_Normal_Freeze_ReturnFalse;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  FActionManager.Register(Action);

  FActionManager.Freeze(0);
  AssertFalse(FActionManager.Run(0));

  AssertEquals(0, Action.Runs);
end;

procedure TActionManagerTestCase.RunAction_Normal_UnFreeze_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  FActionManager.Register(Action);

  FActionManager.Freeze(0);
  AssertFalse(FActionManager.Run(0));
  AssertEquals(0, Action.Runs);

  FActionManager.UnFreeze(0);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.RunAction_Normal_FreezeReset_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);

  FActionManager.Register(Action);

  FActionManager.Freeze(0);
  AssertFalse(FActionManager.Run(0));
  AssertEquals(0, Action.Runs);

  FActionManager.FreezeReset(0);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.RunAction_Normal_IsFreeze_ReturnTrue;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create));
  AssertFalse(FActionManager.IsFreeze(0));
  FActionManager.Freeze(0);

  AssertTrue(FActionManager.IsFreeze(0));
end;

procedure TActionManagerTestCase.RunAction_Normal_SubscribeRun_ReturnTrue;
var
  Data : TIntegerValue;
begin
  Data := TIntegerValue.Create(7);
  try
    FActionManager.Register(NewAction(0, TRunStrategy.TNormal.Create,
      TFreezeStrategy.TNormal.Create));

    FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify,
      TStringValue.Create('ACTION_RUN'));

    AssertTrue(FActionManager.Run(0, Data));

    AssertEquals(7, TIntegerValue(FSubscribeValue).Value);
    AssertEquals('ACTION_RUN', TStringValue(FSuscribeAdditionalValue).Value);
  finally
    Data.Free;
  end;
end;

procedure TActionManagerTestCase.RunAction_Once_ReturnTrue;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TOnce.Create,
    TFreezeStrategy.TNormal.Create));

  AssertTrue(FActionManager.Run(0));
  AssertFalse(FActionManager.IsRegistered(0));
  AssertEquals(1, FDestroyed);
  AssertFalse(FActionManager.Run(0));

  AssertEquals(1, FRuns);
end;

procedure TActionManagerTestCase.RunAction_Once_SubscribeDelete_ReturnTrue;
var
  First, Second : TIntegerValue;
begin
  First := TIntegerValue.Create(11);
  Second := TIntegerValue.Create(-4);
  try
    FActionManager.Register(NewAction(0, TRunStrategy.TOnce.Create,
      TFreezeStrategy.TNormal.Create));

    FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify,
      TStringValue.Create('ACTION_RUN'));
    FActionManager.Subscribe(0, ACTION_DELETE,
      {$IFDEF FPC}@{$ENDIF}ActionNotify, TStringValue.Create('ACTION_DELETE'));
    AssertTrue(FActionManager.Run(0, First));
    AssertFalse(FActionManager.Run(0, Second));

    AssertEquals(1, FRuns);
    AssertEquals(2, FNotifies);
    AssertEquals(11, TIntegerValue(FSubscribeValue).Value);
    AssertEquals('ACTION_DELETE', TStringValue(FSuscribeAdditionalValue).Value);
  finally
    First.Free;
    Second.Free;
  end;
end;

procedure TActionManagerTestCase.RunAction_Times_ReturnTrue;
var
  Values : array[0..2] of TIntegerValue;
  i : Integer;
begin
  for i := 0 to 2 do
    Values[i] := TIntegerValue.Create(-i);
  try
    FActionManager.Register(NewAction(0, TRunStrategy.TTimes.Create(2),
      TFreezeStrategy.TNormal.Create));
    FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify);

    AssertTrue(FActionManager.Run(0, Values[0]));
    AssertTrue(FActionManager.Run(0, Values[1]));
    AssertFalse(FActionManager.Run(0, Values[2]));

    AssertEquals(-1, TIntegerValue(FSubscribeValue).Value);
    AssertEquals(2, FRuns);
    AssertEquals(1, FDestroyed);
  finally
    for i := 0 to 2 do
      Values[i].Free;
  end;
end;

procedure TActionManagerTestCase.RunAction_TimesOne_RunsOnce;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TTimes.Create(1), nil));
  AssertTrue(FActionManager.Run(0));
  AssertFalse(FActionManager.Run(0));
  AssertEquals(1, FRuns);
end;

procedure TActionManagerTestCase.RunAction_TimesZero_RunsOnce;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TTimes.Create(0), nil));
  AssertTrue(FActionManager.Run(0));
  AssertFalse(FActionManager.Run(0));
  AssertEquals(1, FRuns);
end;

procedure TActionManagerTestCase.RunAction_Normal_FreezeNone_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNone.Create);

  FActionManager.Register(Action);
  FActionManager.Freeze(0);
  AssertFalse(FActionManager.IsFreeze(0));
  AssertTrue(FActionManager.Run(0));

  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.RunAction_Normal_FreezeTimes_ReturnTrue;
var
  Action : TTestAction;
begin
  Action := NewAction(0, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TTimes.Create);
  FActionManager.Register(Action);
  FActionManager.Freeze(0);
  FActionManager.Freeze(0);
  FActionManager.UnFreeze(0);
  AssertFalse(FActionManager.Run(0));

  AssertEquals(0, Action.Runs);

  FActionManager.UnFreeze(0);
  AssertTrue(FActionManager.Run(0));

  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.FreezeTimes_UnFreezeMoreThanFreeze_StaysUnfrozen;
begin
  FActionManager.Register(NewAction(0, nil, TFreezeStrategy.TTimes.Create));
  FActionManager.UnFreeze(0);
  FActionManager.UnFreeze(0);
  AssertFalse(FActionManager.IsFreeze(0));
  FActionManager.Freeze(0);
  AssertTrue(FActionManager.IsFreeze(0));
  FActionManager.UnFreeze(0);
  AssertFalse(FActionManager.IsFreeze(0));
end;

procedure TActionManagerTestCase.Destroy_FreesRegisteredActions;
var
  i : Integer;
begin
  for i := 0 to 9 do
    FActionManager.Register(NewAction(i, nil, nil));
  FreeAndNil(FActionManager);
  AssertEquals(10, FDestroyed);
end;

procedure TActionManagerTestCase.Register_SameID_FreesPreviousAction;
var
  Action : TTestAction;
begin
  FActionManager.Register(NewAction(0, nil, nil));
  Action := NewAction(0, nil, nil);
  FActionManager.Register(Action);
  AssertEquals(1, FDestroyed);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.Register_SameActionTwice_KeepsAction;
var
  Action : TTestAction;
begin
  Action := NewAction(0, nil, nil);
  FActionManager.Register(Action);
  FActionManager.Register(Action);
  AssertEquals(0, FDestroyed);
  AssertTrue(FActionManager.Run(Action));
  AssertEquals(1, Action.Runs);
end;

procedure TActionManagerTestCase.Register_Nil_RaiseException;
var
  Raised : Boolean;
begin
  Raised := False;
  try
    FActionManager.Register(nil);
  except
    on E : EArgumentException do
      Raised := True;
  end;
  AssertTrue(Raised);
end;

procedure TActionManagerTestCase.Unregister_FreesActionAndNotifiesDelete;
begin
  FActionManager.Register(NewAction(3, nil, nil));
  FActionManager.Subscribe(3, ACTION_DELETE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('delete'));
  AssertTrue(FActionManager.Unregister(3));
  AssertEquals(1, FDestroyed);
  AssertEquals('delete;', FLog);
  AssertFalse(FActionManager.IsRegistered(3));
  AssertFalse(FActionManager.Run(3));
end;

procedure TActionManagerTestCase.Unregister_NonExists_ReturnFalse;
begin
  AssertFalse(FActionManager.Unregister(3));
end;

procedure TActionManagerTestCase.Create_NilStrategies_UseDefaults;
begin
  FActionManager.Register(NewAction(0, nil, nil));
  AssertTrue(FActionManager.Run(0));
  FActionManager.Freeze(0);
  AssertFalse(FActionManager.Run(0));
  FActionManager.UnFreeze(0);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(2, FRuns);
end;

procedure TActionManagerTestCase.Run_MaxActionID_ReturnTrue;
begin
  FActionManager.Register(NewAction(High(TActionID), nil, nil));
  FActionManager.Subscribe(High(TActionID), ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FActionManager.Run(High(TActionID)));
  AssertFalse(FActionManager.Run(0));
  AssertEquals(1, FRuns);
  AssertEquals(1, FNotifies);
end;

procedure TActionManagerTestCase.Run_ManyActions_ReturnTrue;
var
  i : Integer;
begin
  for i := 0 to 999 do
    FActionManager.Register(NewAction(TActionID(i * 7919),
      TRunStrategy.TOnce.Create, nil));
  for i := 0 to 999 do
    AssertTrue(FActionManager.Run(TActionID(i * 7919)));
  AssertEquals(1000, FRuns);
  AssertEquals(1000, FDestroyed);
end;

procedure TActionManagerTestCase.Subscribe_Freeze_NotifiedOnStateChange;
begin
  FActionManager.Register(NewAction(0, nil, TFreezeStrategy.TTimes.Create));
  FActionManager.Subscribe(0, ACTION_FREEZE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('freeze'));
  FActionManager.Freeze(0);
  FActionManager.Freeze(0);
  AssertEquals('freeze;', FLog);
end;

procedure TActionManagerTestCase.Subscribe_UnFreeze_NotifiedOnStateChange;
begin
  FActionManager.Register(NewAction(0, nil, TFreezeStrategy.TTimes.Create));
  FActionManager.Subscribe(0, ACTION_UNFREEZE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('unfreeze'));
  FActionManager.UnFreeze(0);
  AssertEquals('', FLog);
  FActionManager.Freeze(0);
  FActionManager.Freeze(0);
  FActionManager.UnFreeze(0);
  AssertEquals('', FLog);
  FActionManager.UnFreeze(0);
  AssertEquals('unfreeze;', FLog);
end;

procedure TActionManagerTestCase.Subscribe_FreezeReset_NotifiesUnFreeze;
begin
  FActionManager.Register(NewAction(0, nil, TFreezeStrategy.TTimes.Create));
  FActionManager.Subscribe(0, ACTION_UNFREEZE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('unfreeze'));
  FActionManager.Freeze(0);
  FActionManager.Freeze(0);
  FActionManager.FreezeReset(0);
  AssertEquals('unfreeze;', FLog);
  AssertFalse(FActionManager.IsFreeze(0));
end;

procedure TActionManagerTestCase.Subscribe_Any_ReceivesEveryState;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TTimes.Create(2), nil));
  FActionManager.Subscribe(0, ACTION_ANY, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('any'));
  FActionManager.Freeze(0);
  FActionManager.UnFreeze(0);
  FActionManager.Run(0);
  FActionManager.Run(0);
  AssertEquals('any;any;any;any;any;', FLog);
end;

procedure TActionManagerTestCase.Subscribe_OtherAction_NotNotified;
begin
  FActionManager.Register(NewAction(0, nil, nil));
  FActionManager.Register(NewAction(1, nil, nil));
  FActionManager.Subscribe(1, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(0, FNotifies);
end;

procedure TActionManagerTestCase.Subscribe_BeforeRegister_Notified;
begin
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  FActionManager.Register(NewAction(0, nil, nil));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, FNotifies);
end;

procedure TActionManagerTestCase.Subscribe_NilCallback_RaiseException;
var
  Raised : Boolean;
begin
  Raised := False;
  try
    FActionManager.Subscribe(0, ACTION_RUN, nil, TStringValue.Create('lost'));
  except
    on E : EArgumentException do
      Raised := True;
  end;
  AssertTrue(Raised);
end;

procedure TActionManagerTestCase.Subscribe_AdditionalData_FreedWithManager;
var
  i : Integer;
begin
  for i := 0 to 99 do
    FActionManager.Subscribe(TActionID(i mod 7), ACTION_RUN,
      {$IFDEF FPC}@{$ENDIF}ActionNotify, TIntegerValue.Create(i));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify,
    NoneValue);
  FreeAndNil(FActionManager);
  AssertTrue(NoneValue <> nil);
end;

procedure TActionManagerTestCase.Unsubscribe_RemovesSubscription;
begin
  FActionManager.Register(NewAction(0, nil, nil));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify,
    TStringValue.Create('a'));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('b'));
  FActionManager.Subscribe(0, ACTION_DELETE, {$IFDEF FPC}@{$ENDIF}ActionNotify,
    TStringValue.Create('c'));
  AssertTrue(FActionManager.Unsubscribe(0, ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}ActionNotify));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(0, FNotifies);
  AssertEquals('b;', FLog);
end;

procedure TActionManagerTestCase.Unsubscribe_NotSubscribed_ReturnFalse;
begin
  AssertFalse(FActionManager.Unsubscribe(0, ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}ActionNotify));
  FActionManager.Subscribe(0, ACTION_DELETE, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertFalse(FActionManager.Unsubscribe(0, ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}ActionNotify));
end;

procedure TActionManagerTestCase.Unsubscribe_DuringNotify_IsSafe;
begin
  FActionManager.Register(NewAction(0, nil, nil));
  FActionManager.Subscribe(0, ACTION_RUN,
    {$IFDEF FPC}@{$ENDIF}UnsubscribeSelfNotify, TStringValue.Create('self'));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('log'));
  AssertTrue(FActionManager.Run(0));
  AssertTrue(FActionManager.Run(0));
  AssertEquals('self;log;log;', FLog);
end;

procedure TActionManagerTestCase.RunStrategy_Freeze_FreezesAction;
begin
  FActionManager.Register(NewAction(0, TFreezeAfterRun.Create, nil));
  FActionManager.Subscribe(0, ACTION_FREEZE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('freeze'));
  AssertTrue(FActionManager.Run(0));
  AssertTrue(FActionManager.IsFreeze(0));
  AssertFalse(FActionManager.Run(0));
  AssertEquals('freeze;', FLog);
  AssertEquals(1, FRuns);
end;

procedure TActionManagerTestCase.RunStrategy_Any_RaiseException;
var
  Raised : Boolean;
begin
  FActionManager.Register(NewAction(0, TBrokenRun.Create, nil));
  Raised := False;
  try
    FActionManager.Run(0);
  except
    on E : EActionStateException do
      Raised := True;
  end;
  AssertTrue(Raised);
  AssertTrue(FActionManager.IsRegistered(0));
end;

procedure TActionManagerTestCase.RunAction_RunsItselfRecursively_ReturnFalse;
begin
  FActionManager.Register(NewAction(0, nil, nil,
    {$IFDEF FPC}@{$ENDIF}RunSelfHook));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, FRuns);
end;

procedure TActionManagerTestCase.RunAction_ReplacesItself_NoUseAfterFree;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TOnce.Create, nil,
    {$IFDEF FPC}@{$ENDIF}ReplaceSelfHook));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}ActionNotify);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, FDestroyed);
  AssertEquals(1, FNotifies);
  AssertTrue(FActionManager.IsRegistered(0));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(2, FRuns);
end;

procedure TActionManagerTestCase.RunAction_UnregistersItself_NoUseAfterFree;
begin
  FActionManager.Register(NewAction(0, nil, nil,
    {$IFDEF FPC}@{$ENDIF}UnregisterSelfHook));
  FActionManager.Subscribe(0, ACTION_DELETE, {$IFDEF FPC}@{$ENDIF}LogNotify,
    TStringValue.Create('delete'));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, FDestroyed);
  AssertEquals('delete;', FLog);
  AssertFalse(FActionManager.IsRegistered(0));
end;

procedure TActionManagerTestCase.RunAction_ReregistersItself_KeepsAction;
begin
  FActionManager.Register(NewAction(0, nil, nil,
    {$IFDEF FPC}@{$ENDIF}ReregisterSelfHook));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(0, FDestroyed);
  AssertTrue(FActionManager.IsRegistered(0));
  AssertTrue(FActionManager.Run(0));
  AssertEquals(0, FDestroyed);
end;

procedure TActionManagerTestCase.RunAction_Raises_KeepsAction;
var
  Raised : Boolean;
begin
  FActionManager.Register(NewAction(0, nil, nil,
    {$IFDEF FPC}@{$ENDIF}RaiseHook));
  Raised := False;
  try
    FActionManager.Run(0);
  except
    on E : EInOutError do
      Raised := True;
  end;
  AssertTrue(Raised);
  AssertTrue(FActionManager.IsRegistered(0));
  AssertEquals(0, FDestroyed);
end;

procedure TActionManagerTestCase.RunOnce_SubscriberRunsAgain_NoDoubleFree;
begin
  FActionManager.Register(NewAction(0, TRunStrategy.TOnce.Create, nil));
  FActionManager.Subscribe(0, ACTION_RUN, {$IFDEF FPC}@{$ENDIF}RunAgainNotify);
  AssertTrue(FActionManager.Run(0));
  AssertEquals(1, FRuns);
  AssertEquals(1, FDestroyed);
  AssertEquals('again;', FLog);
end;

initialization
  RegisterTest(
    'TActionManager',
    TActionManagerTestCase{$IFNDEF FPC}.Suite{$ENDIF}
  );
end.
