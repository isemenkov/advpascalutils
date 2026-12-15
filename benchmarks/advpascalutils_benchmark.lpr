program advpascalutils_benchmark;

{$mode objfpc}{$H+}

uses
  SysUtils, DateUtils, utils.any, advutils.event, advutils.action;

type
  TBenchProc = procedure (N : Integer);

  TSink = class
  public
    procedure OnEvent(AData : TAnyValue);
    procedure OnAction(AData : TAnyValue; AdditionalData : TAnyValue);
  end;

  TCountAction = class(TAction)
  protected
    procedure RunAction(AData : TAnyValue); override;
  end;

var
  OldMM, CountingMM : TMemoryManager;
  AllocCount : QWord = 0;
  Sink : Int64 = 0;
  Receiver : TSink;

function CountingGetMem(Size : PtrUInt) : Pointer;
begin
  Inc(AllocCount);
  Result := OldMM.GetMem(Size);
end;

function CountingAllocMem(Size : PtrUInt) : Pointer;
begin
  Inc(AllocCount);
  Result := OldMM.AllocMem(Size);
end;

procedure TSink.OnEvent(AData : TAnyValue);
begin
  Inc(Sink);
end;

procedure TSink.OnAction(AData : TAnyValue; AdditionalData : TAnyValue);
begin
  Inc(Sink);
end;

procedure TCountAction.RunAction(AData : TAnyValue);
begin
  Inc(Sink);
end;

function NewAction(ID : TActionID) : TAction;
begin
  Result := TCountAction.Create(ID, TRunStrategy.TNormal.Create,
    TFreezeStrategy.TNormal.Create);
end;

procedure BenchEventSubscribe(N : Integer);
var
  m : TEventManager;
  i : Integer;
begin
  m := TEventManager.Create;
  for i := 0 to N - 1 do
    m.Subscribe(TEventID(i mod 1024), @Receiver.OnEvent);
  m.Free;
end;

procedure BenchEventRun(N : Integer);
var
  m : TEventManager;
  i : Integer;
begin
  m := TEventManager.Create;
  for i := 0 to 1023 do
    m.Subscribe(TEventID(i), @Receiver.OnEvent);
  for i := 0 to N - 1 do
    m.Run(TEventID(i and 1023), nil);
  m.Free;
end;

procedure BenchEventRun8(N : Integer);
var
  m : TEventManager;
  i : Integer;
begin
  m := TEventManager.Create;
  for i := 0 to 7 do
    m.Subscribe(0, @Receiver.OnEvent);
  for i := 0 to N div 8 - 1 do
    m.Run(0, nil);
  m.Free;
end;

procedure BenchEventRunMiss(N : Integer);
var
  m : TEventManager;
  i : Integer;
begin
  m := TEventManager.Create;
  m.Subscribe(0, @Receiver.OnEvent);
  for i := 0 to N - 1 do
    if m.Run(TEventID(1 + i and 1023), nil) then
      Inc(Sink);
  m.Free;
end;

procedure BenchEventSubscribeUnsubscribe(N : Integer);
var
  m : TEventManager;
  i : Integer;
begin
  m := TEventManager.Create;
  for i := 0 to N - 1 do
  begin
    m.Subscribe(TEventID(i and 15), @Receiver.OnEvent);
    m.Unsubscribe(TEventID(i and 15), @Receiver.OnEvent);
  end;
  m.Free;
end;

procedure BenchActionRegister(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  for i := 0 to N - 1 do
    m.Register(NewAction(TActionID(i)));
  m.Free;
end;

procedure BenchActionRun(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  for i := 0 to 1023 do
    m.Register(NewAction(TActionID(i)));
  for i := 0 to N - 1 do
    m.Run(TActionID(i and 1023));
  m.Free;
end;

procedure BenchActionRunSubscribed(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  for i := 0 to 1023 do
  begin
    m.Register(NewAction(TActionID(i)));
    m.Subscribe(TActionID(i), ACTION_RUN, @Receiver.OnAction);
  end;
  for i := 0 to N - 1 do
    m.Run(TActionID(i and 1023));
  m.Free;
end;

procedure BenchActionRunMiss(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  m.Register(NewAction(0));
  for i := 0 to N - 1 do
    if m.Run(TActionID(1 + i and 1023)) then
      Inc(Sink);
  m.Free;
end;

procedure BenchActionOnce(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  m.Subscribe(0, ACTION_DELETE, @Receiver.OnAction);
  for i := 0 to N - 1 do
    m.Run(TCountAction.Create(0, TRunStrategy.TOnce.Create,
      TFreezeStrategy.TNormal.Create));
  m.Free;
end;

procedure BenchActionFreeze(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  m.Register(NewAction(0));
  m.Subscribe(0, ACTION_FREEZE, @Receiver.OnAction);
  for i := 0 to N div 2 - 1 do
  begin
    m.Freeze(0);
    m.UnFreeze(0);
  end;
  m.Free;
end;

procedure BenchActionSubscribeUnsubscribe(N : Integer);
var
  m : TActionManager;
  i : Integer;
begin
  m := TActionManager.Create;
  for i := 0 to N - 1 do
  begin
    m.Subscribe(TActionID(i and 15), ACTION_RUN, @Receiver.OnAction);
    m.Unsubscribe(TActionID(i and 15), ACTION_RUN, @Receiver.OnAction);
  end;
  m.Free;
end;

procedure Run(const AName : String; AProc : TBenchProc; N : Integer);
var
  start : TDateTime;
  ms : Int64;
  allocs : QWord;
  heapBefore, leaked : PtrInt;
begin
  AProc(N div 100);
  heapBefore := GetFPCHeapStatus.CurrHeapUsed;
  AllocCount := 0;
  start := Now;
  AProc(N);
  ms := MilliSecondsBetween(Now, start);
  allocs := AllocCount;
  leaked := PtrInt(GetFPCHeapStatus.CurrHeapUsed) - heapBefore;
  WriteLn(Format('%-34s %10d %8d %10.1f %10.2f %14d',
    [AName, N, ms, ms * 1e6 / N, allocs / N, leaked]));
end;

var
  Scale : Integer = 1;

begin
  if ParamCount > 0 then
    Scale := StrToIntDef(ParamStr(1), 1);

  Receiver := TSink.Create;

  GetMemoryManager(OldMM);
  CountingMM := OldMM;
  CountingMM.GetMem := @CountingGetMem;
  CountingMM.AllocMem := @CountingAllocMem;
  SetMemoryManager(CountingMM);

  WriteLn(Format('%-34s %10s %8s %10s %10s %14s',
    ['benchmark', 'n', 'ms', 'ns/op', 'allocs/op', 'leaked bytes']));
  Run('TEventManager.Subscribe', @BenchEventSubscribe, 2000000 * Scale);
  Run('TEventManager.Run', @BenchEventRun, 5000000 * Scale);
  Run('TEventManager.Run 8 subscribers', @BenchEventRun8, 5000000 * Scale);
  Run('TEventManager.Run miss', @BenchEventRunMiss, 1000000 * Scale);
  Run('TEventManager subscribe/unsub', @BenchEventSubscribeUnsubscribe,
    2000000 * Scale);
  Run('TActionManager.Register', @BenchActionRegister, 1000000 * Scale);
  Run('TActionManager.Run', @BenchActionRun, 5000000 * Scale);
  Run('TActionManager.Run subscribed', @BenchActionRunSubscribed,
    5000000 * Scale);
  Run('TActionManager.Run miss', @BenchActionRunMiss, 1000000 * Scale);
  Run('TActionManager.Run TOnce', @BenchActionOnce, 1000000 * Scale);
  Run('TActionManager freeze/unfreeze', @BenchActionFreeze, 5000000 * Scale);
  Run('TActionManager subscribe/unsub', @BenchActionSubscribeUnsubscribe,
    2000000 * Scale);

  SetMemoryManager(OldMM);
  Receiver.Free;
  if Sink = 0 then
    WriteLn;
end.
