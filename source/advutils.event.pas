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

unit advutils.event;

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
  { Event unique id type. }
  TEventID = type Cardinal;

  { Event manager. }
  TEventManager = class
  public
    type
      { Event subscribe callback. }
      TEventCallback = procedure (AData : TAnyValue) of object;
  public
    constructor Create;
    destructor Destroy; override;

    { Run event. Calls every callback subscribed to AEventID in subscription
      order. AData stays owned by the caller. Return False if event has no
      subscribers. }
    function Run(AEventID : TEventID; AData : TAnyValue = nil) : Boolean;

    { Subscribe for event. }
    procedure Subscribe(AEventID : TEventID; ACallback : TEventCallback);

    { Remove every subscription of ACallback to AEventID. Safe to call from a
      running callback. Return False if nothing was subscribed. }
    function Unsubscribe(AEventID : TEventID; ACallback : TEventCallback) :
      Boolean;

    { Return True if AEventID has subscribers. }
    function HasSubscribers(AEventID : TEventID) : Boolean;
  protected
    type
      TEventIDCompareFunctor = class
        ({$IFDEF FPC}specialize{$ENDIF} TBinaryFunctor<TEventID, Integer>)
      public
        function Call(AValue1, AValue2 : TEventID) : Integer; override;
      end;

      TSubscriber = record
        Callback : TEventCallback;
        Removed : Boolean;
      end;

      TSubscribers = class
      public
        Items : array of TSubscriber;
        Count : Integer;
        RunDepth : Integer;
        RemovedCount : Integer;

        procedure Add(ACallback : TEventCallback);
        procedure Compact;
      end;

      TSubscribersContainer = {$IFDEF FPC}specialize{$ENDIF}
        THashTable<TEventID, TSubscribers, TEventIDCompareFunctor>;
  protected
    procedure ReleaseSubscribers(AEventID : TEventID; ASubscribers :
      TSubscribers);
  protected
    FSubscribers : TSubscribersContainer;
  end;

  { Generate a hash key for TEventID value. }
  function HashEventID(AEventID : TEventID) : Cardinal;

implementation

function SameCallback(A, B : TEventManager.TEventCallback) : Boolean;
begin
  Result := (TMethod(A).Code = TMethod(B).Code) and
    (TMethod(A).Data = TMethod(B).Data);
end;

function HashEventID(AEventID : TEventID) : Cardinal;
begin
  Result := Cardinal(AEventID);
end;

{ TEventManager.TEventIDCompareFunctor }

function TEventManager.TEventIDCompareFunctor.Call(AValue1, AValue2 :
  TEventID) : Integer;
begin
  if AValue1 < AValue2 then
    Result := -1
  else if AValue2 < AValue1 then
    Result := 1
  else
    Result := 0;
end;

{ TEventManager.TSubscribers }

procedure TEventManager.TSubscribers.Add(ACallback : TEventCallback);
begin
  if Count = Length(Items) then
    SetLength(Items, 4 + Count * 2);

  Items[Count].Callback := ACallback;
  Items[Count].Removed := False;
  Inc(Count);
end;

procedure TEventManager.TSubscribers.Compact;
var
  i, j : Integer;
begin
  j := 0;
  for i := 0 to Count - 1 do
  begin
    if not Items[i].Removed then
    begin
      Items[j] := Items[i];
      Inc(j);
    end;
  end;
  Count := j;
  RemovedCount := 0;
end;

{ TEventManager }

constructor TEventManager.Create;
begin
  inherited Create;
  FSubscribers := TSubscribersContainer.Create(@HashEventID);
end;

destructor TEventManager.Destroy;
var
  Iterator : TSubscribersContainer.TIterator;
begin
  if FSubscribers <> nil then
  begin
    Iterator := FSubscribers.FirstEntry;
    try
      while Iterator.HasValue do
      begin
        Iterator.Value.Free;
        Iterator.Advance;
      end;
    finally
      Iterator.Free;
    end;
  end;

  FreeAndNil(FSubscribers);
  inherited Destroy;
end;

procedure TEventManager.ReleaseSubscribers(AEventID : TEventID; ASubscribers
  : TSubscribers);
begin
  if (ASubscribers.RunDepth > 0) or (ASubscribers.RemovedCount = 0) then
    Exit;

  ASubscribers.Compact;

  if ASubscribers.Count = 0 then
  begin
    FSubscribers.Remove(AEventID);
    ASubscribers.Free;
  end;
end;

function TEventManager.Run(AEventID : TEventID; AData : TAnyValue) : Boolean;
var
  Subscribers : TSubscribers;
  i, Count : Integer;
  Callback : TEventCallback;
begin
  Result := False;
  Subscribers := FSubscribers.SearchDefault(AEventID, nil);
  if Subscribers = nil then
    Exit;

  Count := Subscribers.Count;
  Inc(Subscribers.RunDepth);
  try
    for i := 0 to Count - 1 do
    begin
      if Subscribers.Items[i].Removed then
        Continue;

      Callback := Subscribers.Items[i].Callback;
      Callback(AData);
      Result := True;
    end;
  finally
    Dec(Subscribers.RunDepth);
    ReleaseSubscribers(AEventID, Subscribers);
  end;
end;

procedure TEventManager.Subscribe(AEventID : TEventID; ACallback :
  TEventCallback);
var
  Subscribers : TSubscribers;
begin
  if not Assigned(ACallback) then
    raise EArgumentException.Create('Event callback is not assigned.');

  Subscribers := FSubscribers.SearchDefault(AEventID, nil);
  if Subscribers = nil then
  begin
    Subscribers := TSubscribers.Create;
    FSubscribers.Insert(AEventID, Subscribers);
  end;

  Subscribers.Add(ACallback);
end;

function TEventManager.Unsubscribe(AEventID : TEventID; ACallback :
  TEventCallback) : Boolean;
var
  Subscribers : TSubscribers;
  i : Integer;
begin
  Result := False;
  Subscribers := FSubscribers.SearchDefault(AEventID, nil);
  if Subscribers = nil then
    Exit;

  for i := 0 to Subscribers.Count - 1 do
  begin
    if (not Subscribers.Items[i].Removed) and
      SameCallback(Subscribers.Items[i].Callback, ACallback) then
    begin
      Subscribers.Items[i].Removed := True;
      Inc(Subscribers.RemovedCount);
      Result := True;
    end;
  end;

  ReleaseSubscribers(AEventID, Subscribers);
end;

function TEventManager.HasSubscribers(AEventID : TEventID) : Boolean;
var
  Subscribers : TSubscribers;
begin
  Subscribers := FSubscribers.SearchDefault(AEventID, nil);
  Result := (Subscribers <> nil) and
    (Subscribers.Count > Subscribers.RemovedCount);
end;

end.
