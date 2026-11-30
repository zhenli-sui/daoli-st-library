# DEFECT R97 — 隔离件清单（S0 裁决 2026-11-30）

## Q-1 FC_DL_HoistSpeedDiagramCalc.st
- 裁决：维持 S5 拒收（道3 语义去重）。
- 原因：与库内既有 DL_Motion/FC_DL_CalcMoveTime 输出集完全一致、核心式同为 Sacc=v²/(2a) + 三角退化判据 + Tflat 式；仅单位/命名不同，无新增工程价值。与同批 FC_DL_ElevatorDoorProfileCalc 1:1 同构。
- 一行修法：改写为对 FC_DL_CalcMoveTime 的薄封装（保留提升机单位 m 与域闸口径），或作为电梯/提升机专用入口判有效变体（须 S0 专项复议）——下一轮二选一收口。

## Q-2 FC_DL_ElevatorDoorProfileCalc.st
- 裁决：维持 S5 拒收（道3 语义去重）。
- 原因：与 FC_DL_CalcMoveTime 语义等价；门机曲线无独立于通用梯形的行业约束（无关门力限/遇阻回退/门宽分档判据），域闸仅数值上下限。
- 一行修法：同 Q-1，薄封装或专项复议有效变体。

> 两件不计产出，registry/JSONL 均未登记。隔离 Dirac。
