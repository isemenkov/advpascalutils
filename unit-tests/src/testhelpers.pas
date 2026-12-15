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

unit testhelpers;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}

interface

uses
  SysUtils
  {$IFDEF FPC}, fpcunit{$ELSE}, TestFramework{$ENDIF};

type
  { Fails a test which, together with its SetUp and TearDown, leaves heap
    memory allocated. }
  TLeakCheckTestCase = class(TTestCase)
  protected
    {$IFDEF FPC}
    procedure RunBare; override;
    {$ENDIF}
  public
    {$IFNDEF FPC}
    procedure AssertTrue (ACondition : Boolean);
    procedure AssertFalse (ACondition : Boolean);
    procedure AssertEquals (Expected, Actual : Integer); overload;
    procedure AssertEquals (Expected, Actual : String); overload;
    procedure AssertNull (AObject : TObject);
    procedure AssertNotNull (AObject : TObject);
    procedure AssertSame (Expected, Actual : TObject);
    {$ENDIF}
  end;

implementation

{$IFDEF FPC}
procedure TLeakCheckTestCase.RunBare;
var
  HeapUsed : PtrUInt;
begin
  HeapUsed := GetFPCHeapStatus.CurrHeapUsed;
  inherited RunBare;
  if GetFPCHeapStatus.CurrHeapUsed <> HeapUsed then
    Fail(Format('Heap leak: %d bytes',
      [PtrInt(GetFPCHeapStatus.CurrHeapUsed) - PtrInt(HeapUsed)]));
end;
{$ENDIF}

{$IFNDEF FPC}
procedure TLeakCheckTestCase.AssertTrue (ACondition : Boolean);
begin
  CheckTrue(ACondition);
end;

procedure TLeakCheckTestCase.AssertFalse (ACondition : Boolean);
begin
  CheckFalse(ACondition);
end;

procedure TLeakCheckTestCase.AssertEquals (Expected, Actual : Integer);
begin
  CheckEquals(Expected, Actual);
end;

procedure TLeakCheckTestCase.AssertEquals (Expected, Actual : String);
begin
  CheckEquals(Expected, Actual);
end;

procedure TLeakCheckTestCase.AssertNull (AObject : TObject);
begin
  CheckNull(AObject);
end;

procedure TLeakCheckTestCase.AssertNotNull (AObject : TObject);
begin
  CheckNotNull(AObject);
end;

procedure TLeakCheckTestCase.AssertSame (Expected, Actual : TObject);
begin
  CheckSame(Expected, Actual);
end;
{$ENDIF}

end.
