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
(******************************************************************************)

unit advutils.action;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}
{$IFOPT D+}
  {$DEFINE DEBUG}
{$ENDIF}

interface

uses
  SysUtils, utils.any, container.hashtable, utils.functor;

type
  TActionState = (
    ACTION_RUN,
    ACTION_FREEZE,
    ACTION_UNFREEZE,
    ACTION_DELETE,
    ACTION_ANY
  );

  EActionStateException = class(Exception);

  { Action run strategies. }
  TRunStrategy = class
  type
    { Base run strategy class. }
    TStrategy = class
    public
      { Return state of action after it runs: ACTION_RUN keeps the action,
        ACTION_DELETE removes it, ACTION_FREEZE and ACTION_UNFREEZE change its
        freeze state. }
      function After : TActionState; virtual; abstract;
    end;

    { Runs normal. }
    TNormal = class(TStrategy)
    public
      function After : TActionState; override;
    end;

    { Runs only one times. }
    TOnce = class(TStrategy)
    public
      function After : TActionState; override;
    end;

    { Runs a specific number of times, at least once. }
    TTimes = class(TStrategy)
    public
      constructor Create(ATimes : Cardinal);
      function After : TActionState; override;
    protected
      FTimes : Cardinal;
      FRunsCount : Cardinal;
    end;
  end;

  { Action freeze strategies. }
  TFreezeStrategy = class
  type
    { Base freeze strategy class. }
    TStrategy = class
    public
      { Freeze action. }
      procedure Freeze; virtual; abstract;

      { Unfreeze action. }
      procedure UnFreeze; virtual; abstract;

      { Reset freeze counter. }
      procedure FreezeReset; virtual; abstract;

      { Check if action is freeze. }
      function IsFreeze : Boolean; virtual; abstract;
    end;

    { Action cann't freeze. }
    TNone = class(TStrategy)
    public
      procedure Freeze; override;
      procedure UnFreeze; override;
      procedure FreezeReset; override;
      function IsFreeze : Boolean; override;
    end;

    { Action can be freeze and unfreeze regular. }
    TNormal = class(TStrategy)
    public
      constructor Create;
      procedure Freeze; override;
      procedure UnFreeze; override;
      procedure FreezeReset; override;
      function IsFreeze : Boolean; override;
    protected
      FFreeze : Boolean;
    end;

    { Action stays frozen until it is unfrozen as many times as it was
      frozen. }
    TTimes = class(TStrategy)
    public
      constructor Create;
      procedure Freeze; override;
      procedure UnFreeze; override;
      procedure FreezeReset; override;
      function IsFreeze : Boolean; override;
    protected
      FFreezeCount : Cardinal;
    end;
  end;

  { Action unique ID type. }
  TActionID = type Cardinal;

  { Action base class. }
  TAction = class
  public
    { Action owns its strategies. A nil ARunStrategy means TRunStrategy.TNormal,
      a nil AFreezeStrategy means TFreezeStrategy.TNormal. }
    constructor Create(ActionID : TActionID; ARunStrategy :
      TRunStrategy.TStrategy; AFreezeStrategy : TFreezeStrategy.TStrategy);
    destructor Destroy; override;

    { Run action. }
    function Run (AData : TAnyValue) : TActionState;

    { Freeze action. }
    procedure Freeze;
      {$IFNDEF DEBUG}inline;{$ENDIF}

    { Unfreeze action. }
    procedure UnFreeze;
      {$IFNDEF DEBUG}inline;{$ENDIF}

    { Action varranty unfreeze. }
    procedure FreezeReset;
      {$IFNDEF DEBUG}inline;{$ENDIF}

    { Check if action is freeze. }
    function IsFreeze : Boolean;
      {$IFNDEF DEBUG}inline;{$ENDIF}
  protected
    { Do something. }
    procedure RunAction (AData : TAnyValue); virtual; abstract;
  protected
    FActionID : TActionID;
    FRunStrategy : TRunStrategy.TStrategy;
    FFreezeStrategy : TFreezeStrategy.TStrategy;
    FRunning : Boolean;
    FDetached : Boolean;
  public
    property ID : TActionID read FActionID;
  end;

  { Action manager. Registered actions and subscription AdditionalData values
    are owned by the manager. Data passed to Run stays owned by the caller. }
  TActionManager = class
  public
    type
      { Action subscribe callback. }
      TActionCallback = procedure (AData : TAnyValue; AdditionalData :
        TAnyValue) of object;
  public
    constructor Create;
    destructor Destroy; override;

    { Register action. An action already registered with the same ID is
      freed. }
    procedure Register(Action : TAction);

    { Remove action, free it and notify ACTION_DELETE subscribers. Return False
      if action is not registered. }
    function Unregister(ActionID : TActionID) : Boolean;

    { Return True if action is registered. }
    function IsRegistered(ActionID : TActionID) : Boolean;

    { Run action. Return False if action is not registered, is frozen or is
      already running. }
    function Run(ActionID : TActionID; AData : TAnyValue = nil) : Boolean;
      overload;

    { Register action and run it. }
    function Run(Action : TAction; AData : TAnyValue = nil) : Boolean; overload;

    { Freeze action. }
    procedure Freeze(ActionID : TActionID);

    { Unfreeze action. }
    procedure UnFreeze(ActionID : TActionID);

    { Action varranty unfreeze. }
    procedure FreezeReset(ActionID : TActionID);

    { Check if action is freeze. }
    function IsFreeze(ActionID : TActionID) : Boolean;

    { Subscribe for action state. ACTION_FREEZE and ACTION_UNFREEZE are sent
      when the action freeze state changes, ACTION_ANY receives every state.
      AdditionalData is owned by the subscription, pass a separate instance
      for every subscription. }
    procedure Subscribe(ActionID : TActionID; AState : TActionState; ACallback :
      TActionCallback; AdditionalData : TAnyValue = nil);

    { Remove every subscription of ACallback to AState of action and free its
      AdditionalData. Safe to call from a running callback. Return False if
      nothing was subscribed. }
    function Unsubscribe(ActionID : TActionID; AState : TActionState;
      ACallback : TActionCallback) : Boolean;
  protected
    type
      TActionIDCompareFunctor = class
        ({$IFDEF FPC}specialize{$ENDIF} TBinaryFunctor<TActionID, Integer>)
      public
        function Call(AValue1, AValue2 : TActionID) : Integer; override;
      end;

      TActionsContainer = {$IFDEF FPC}specialize{$ENDIF} THashTable<TActionID,
        TAction, TActionIDCompareFunctor>;

      TSubscribeItem = record
        State : TActionState;
        AdditionalData : TAnyValue;
        Callback : TActionCallback;
        Removed : Boolean;
      end;

      TSubscribers = class
      public
        Items : array of TSubscribeItem;
        Count : Integer;
        RunDepth : Integer;
        RemovedCount : Integer;

        destructor Destroy; override;
        procedure Add(AState : TActionState; ACallback : TActionCallback;
          AdditionalData : TAnyValue);
        procedure Compact;
      end;

      TSubscribersContainer = {$IFDEF FPC}specialize{$ENDIF}
        THashTable<TActionID, TSubscribers, TActionIDCompareFunctor>;
  protected
    { Search action. }
    function SearchAction(ActionID : TActionID) : TAction;
      {$IFNDEF DEBUG}inline;{$ENDIF}

    { Free action or, if it is running, leave it to the running Run call. }
    procedure ReleaseAction(Action : TAction);

    procedure NotifySubscribers(ActionID : TActionID; AState : TActionState;
      AData : TAnyValue);
    procedure ReleaseSubscribers(ActionID : TActionID; ASubscribers :
      TSubscribers);
  protected
    FActions : TActionsContainer;
    FSubscribers : TSubscribersContainer;
  end;

  { Generate a hash key for TActionID value. }
  function HashActionID(ActionID : TActionID) : Cardinal;

implementation

function SameCallback(A, B : TActionManager.TActionCallback) : Boolean;
begin
  Result := (TMethod(A).Code = TMethod(B).Code) and
    (TMethod(A).Data = TMethod(B).Data);
end;

procedure FreeAnyValue(AValue : TAnyValue);
begin
  if AValue <> NoneValue then
    AValue.Free;
end;

function HashActionID(ActionID : TActionID) : Cardinal;
begin
  Result := Cardinal(ActionID);
end;

{ TRunStrategy.TNormal }

function TRunStrategy.TNormal.After : TActionState;
begin
  Result := ACTION_RUN;
end;

{ TRunStrategy.TOnce }

function TRunStrategy.TOnce.After : TActionState;
begin
  Result := ACTION_DELETE;
end;

{ TRunStrategy.TTimes }

constructor TRunStrategy.TTimes.Create(ATimes : Cardinal);
begin
  inherited Create;
  FTimes := ATimes;
  FRunsCount := 0;
end;

function TRunStrategy.TTimes.After : TActionState;
begin
  Inc(FRunsCount);

  if FRunsCount >= FTimes then
    Result := ACTION_DELETE
  else
    Result := ACTION_RUN;
end;

{ TFreezeStrategy.TNone }

procedure TFreezeStrategy.TNone.Freeze;
begin
end;

procedure TFreezeStrategy.TNone.UnFreeze;
begin
end;

procedure TFreezeStrategy.TNone.FreezeReset;
begin
end;

function TFreezeStrategy.TNone.IsFreeze : Boolean;
begin
  Result := False;
end;

{ TFreezeStrategy.TNormal }

constructor TFreezeStrategy.TNormal.Create;
begin
  inherited Create;
  FFreeze := False;
end;

procedure TFreezeStrategy.TNormal.Freeze;
begin
  FFreeze := True;
end;

procedure TFreezeStrategy.TNormal.UnFreeze;
begin
  FFreeze := False;
end;

procedure TFreezeStrategy.TNormal.FreezeReset;
begin
  FFreeze := False;
end;

function TFreezeStrategy.TNormal.IsFreeze : Boolean;
begin
  Result := FFreeze;
end;

{ TFreezeStrategy.TTimes }

constructor TFreezeStrategy.TTimes.Create;
begin
  inherited Create;
  FFreezeCount := 0;
end;

procedure TFreezeStrategy.TTimes.Freeze;
begin
  if FFreezeCount < High(Cardinal) then
    Inc(FFreezeCount);
end;

procedure TFreezeStrategy.TTimes.UnFreeze;
begin
  if FFreezeCount > 0 then
    Dec(FFreezeCount);
end;

procedure TFreezeStrategy.TTimes.FreezeReset;
begin
  FFreezeCount := 0;
end;

function TFreezeStrategy.TTimes.IsFreeze : Boolean;
begin
  Result := FFreezeCount <> 0;
end;

{ TAction }

constructor TAction.Create(ActionID : TActionID; ARunStrategy :
  TRunStrategy.TStrategy; AFreezeStrategy : TFreezeStrategy.TStrategy);
begin
  inherited Create;
  FActionID := ActionID;

  if ARunStrategy = nil then
    ARunStrategy := TRunStrategy.TNormal.Create;
  if AFreezeStrategy = nil then
    AFreezeStrategy := TFreezeStrategy.TNormal.Create;

  FRunStrategy := ARunStrategy;
  FFreezeStrategy := AFreezeStrategy;
end;

destructor TAction.Destroy;
begin
  FreeAndNil(FRunStrategy);
  FreeAndNil(FFreezeStrategy);
  inherited Destroy;
end;

procedure TAction.Freeze;
begin
  FFreezeStrategy.Freeze;
end;

procedure TAction.UnFreeze;
begin
  FFreezeStrategy.UnFreeze;
end;

procedure TAction.FreezeReset;
begin
  FFreezeStrategy.FreezeReset;
end;

function TAction.IsFreeze : Boolean;
begin
  Result := FFreezeStrategy.IsFreeze;
end;

function TAction.Run (AData : TAnyValue) : TActionState;
begin
  if FFreezeStrategy.IsFreeze then
  begin
    Result := ACTION_RUN;
    Exit;
  end;

  RunAction(AData);
  Result := FRunStrategy.After;
end;

{ TActionManager.TActionIDCompareFunctor }

function TActionManager.TActionIDCompareFunctor.Call(AValue1, AValue2 :
  TActionID) : Integer;
begin
  if AValue1 < AValue2 then
    Result := -1
  else if AValue2 < AValue1 then
    Result := 1
  else
    Result := 0;
end;

{ TActionManager.TSubscribers }

destructor TActionManager.TSubscribers.Destroy;
var
  i : Integer;
begin
  for i := 0 to Count - 1 do
    FreeAnyValue(Items[i].AdditionalData);
  inherited Destroy;
end;

procedure TActionManager.TSubscribers.Add(AState : TActionState; ACallback :
  TActionCallback; AdditionalData : TAnyValue);
begin
  if Count = Length(Items) then
    SetLength(Items, 4 + Count * 2);

  Items[Count].State := AState;
  Items[Count].Callback := ACallback;
  Items[Count].AdditionalData := AdditionalData;
  Items[Count].Removed := False;
  Inc(Count);
end;

procedure TActionManager.TSubscribers.Compact;
var
  i, j : Integer;
begin
  j := 0;
  for i := 0 to Count - 1 do
  begin
    if Items[i].Removed then
    begin
      FreeAnyValue(Items[i].AdditionalData);
      Continue;
    end;

    Items[j] := Items[i];
    Inc(j);
  end;
  Count := j;
  RemovedCount := 0;
end;

{ TActionManager }

constructor TActionManager.Create;
begin
  inherited Create;
  FActions := TActionsContainer.Create(@HashActionID);
  FSubscribers := TSubscribersContainer.Create(@HashActionID);
end;

destructor TActionManager.Destroy;
var
  ActionsIterator : TActionsContainer.TIterator;
  SubscribersIterator : TSubscribersContainer.TIterator;
begin
  if FActions <> nil then
  begin
    ActionsIterator := FActions.FirstEntry;
    try
      while ActionsIterator.HasValue do
      begin
        ReleaseAction(ActionsIterator.Value);
        ActionsIterator.Advance;
      end;
    finally
      ActionsIterator.Free;
    end;
  end;

  if FSubscribers <> nil then
  begin
    SubscribersIterator := FSubscribers.FirstEntry;
    try
      while SubscribersIterator.HasValue do
      begin
        SubscribersIterator.Value.Free;
        SubscribersIterator.Advance;
      end;
    finally
      SubscribersIterator.Free;
    end;
  end;

  FreeAndNil(FActions);
  FreeAndNil(FSubscribers);
  inherited Destroy;
end;

function TActionManager.SearchAction(ActionID : TActionID) : TAction;
begin
  Result := FActions.SearchDefault(ActionID, nil);
end;

procedure TActionManager.ReleaseAction(Action : TAction);
begin
  if Action.FRunning then
    Action.FDetached := True
  else
    Action.Free;
end;

procedure TActionManager.Register(Action : TAction);
var
  Registered : TAction;
begin
  if Action = nil then
    raise EArgumentException.Create('Action is not assigned.');

  Registered := SearchAction(Action.ID);
  if Registered = Action then
    Exit;

  Action.FDetached := False;
  FActions.Insert(Action.ID, Action);

  if Registered <> nil then
    ReleaseAction(Registered);
end;

function TActionManager.Unregister(ActionID : TActionID) : Boolean;
var
  Action : TAction;
begin
  Action := SearchAction(ActionID);
  if Action = nil then
  begin
    Result := False;
    Exit;
  end;

  FActions.Remove(ActionID);
  ReleaseAction(Action);
  NotifySubscribers(ActionID, ACTION_DELETE, nil);
  Result := True;
end;

function TActionManager.IsRegistered(ActionID : TActionID) : Boolean;
begin
  Result := FActions.HasKey(ActionID);
end;

function TActionManager.Run(ActionID : TActionID; AData : TAnyValue) : Boolean;
var
  Action : TAction;
  State : TActionState;
  Detached : Boolean;
begin
  Action := SearchAction(ActionID);

  if (Action = nil) or Action.FRunning or Action.IsFreeze then
  begin
    Result := False;
    Exit;
  end;

  Action.FRunning := True;
  try
    State := Action.Run(AData);
  finally
    Action.FRunning := False;
    Detached := Action.FDetached;
    if Detached then
      Action.Free;
  end;

  if State = ACTION_ANY then
    raise EActionStateException.Create('Impossible action state.');

  if (not Detached) and (State = ACTION_DELETE) then
  begin
    FActions.Remove(ActionID);
    Action.Free;
  end;

  NotifySubscribers(ActionID, ACTION_RUN, AData);

  if not Detached then
  begin
    case State of
      ACTION_DELETE : NotifySubscribers(ActionID, ACTION_DELETE, AData);
      ACTION_FREEZE : Freeze(ActionID);
      ACTION_UNFREEZE : UnFreeze(ActionID);
    end;
  end;

  Result := True;
end;

function TActionManager.Run(Action : TAction; AData : TAnyValue) : Boolean;
begin
  Register(Action);
  Result := Run(Action.ID, AData);
end;

procedure TActionManager.Freeze(ActionID : TActionID);
var
  Action : TAction;
  WasFreeze : Boolean;
begin
  Action := SearchAction(ActionID);
  if Action = nil then
    Exit;

  WasFreeze := Action.IsFreeze;
  Action.Freeze;

  if (not WasFreeze) and Action.IsFreeze then
    NotifySubscribers(ActionID, ACTION_FREEZE, nil);
end;

procedure TActionManager.UnFreeze(ActionID : TActionID);
var
  Action : TAction;
  WasFreeze : Boolean;
begin
  Action := SearchAction(ActionID);
  if Action = nil then
    Exit;

  WasFreeze := Action.IsFreeze;
  Action.UnFreeze;

  if WasFreeze and (not Action.IsFreeze) then
    NotifySubscribers(ActionID, ACTION_UNFREEZE, nil);
end;

procedure TActionManager.FreezeReset(ActionID : TActionID);
var
  Action : TAction;
  WasFreeze : Boolean;
begin
  Action := SearchAction(ActionID);
  if Action = nil then
    Exit;

  WasFreeze := Action.IsFreeze;
  Action.FreezeReset;

  if WasFreeze and (not Action.IsFreeze) then
    NotifySubscribers(ActionID, ACTION_UNFREEZE, nil);
end;

function TActionManager.IsFreeze(ActionID : TActionID) : Boolean;
var
  Action : TAction;
begin
  Action := SearchAction(ActionID);
  Result := (Action <> nil) and Action.IsFreeze;
end;

procedure TActionManager.Subscribe(ActionID : TActionID; AState : TActionState;
  ACallback : TActionCallback; AdditionalData : TAnyValue);
var
  Subscribers : TSubscribers;
begin
  if not Assigned(ACallback) then
  begin
    FreeAnyValue(AdditionalData);
    raise EArgumentException.Create('Action callback is not assigned.');
  end;

  Subscribers := FSubscribers.SearchDefault(ActionID, nil);
  if Subscribers = nil then
  begin
    Subscribers := TSubscribers.Create;
    FSubscribers.Insert(ActionID, Subscribers);
  end;

  Subscribers.Add(AState, ACallback, AdditionalData);
end;

function TActionManager.Unsubscribe(ActionID : TActionID; AState :
  TActionState; ACallback : TActionCallback) : Boolean;
var
  Subscribers : TSubscribers;
  i : Integer;
begin
  Result := False;
  Subscribers := FSubscribers.SearchDefault(ActionID, nil);
  if Subscribers = nil then
    Exit;

  for i := 0 to Subscribers.Count - 1 do
  begin
    if (not Subscribers.Items[i].Removed) and
      (Subscribers.Items[i].State = AState) and
      SameCallback(Subscribers.Items[i].Callback, ACallback) then
    begin
      Subscribers.Items[i].Removed := True;
      Inc(Subscribers.RemovedCount);
      Result := True;
    end;
  end;

  ReleaseSubscribers(ActionID, Subscribers);
end;

procedure TActionManager.ReleaseSubscribers(ActionID : TActionID;
  ASubscribers : TSubscribers);
begin
  if (ASubscribers.RunDepth > 0) or (ASubscribers.RemovedCount = 0) then
    Exit;

  ASubscribers.Compact;

  if ASubscribers.Count = 0 then
  begin
    FSubscribers.Remove(ActionID);
    ASubscribers.Free;
  end;
end;

procedure TActionManager.NotifySubscribers(ActionID : TActionID; AState :
  TActionState; AData : TAnyValue);
var
  Subscribers : TSubscribers;
  i, Count : Integer;
  Callback : TActionCallback;
begin
  Subscribers := FSubscribers.SearchDefault(ActionID, nil);
  if Subscribers = nil then
    Exit;

  Count := Subscribers.Count;
  Inc(Subscribers.RunDepth);
  try
    for i := 0 to Count - 1 do
    begin
      if Subscribers.Items[i].Removed or ((Subscribers.Items[i].State <> AState)
        and (Subscribers.Items[i].State <> ACTION_ANY)) then
        Continue;

      Callback := Subscribers.Items[i].Callback;
      Callback(AData, Subscribers.Items[i].AdditionalData);
    end;
  finally
    Dec(Subscribers.RunDepth);
    ReleaseSubscribers(ActionID, Subscribers);
  end;
end;

end.
