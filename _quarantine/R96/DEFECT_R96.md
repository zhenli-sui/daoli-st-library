# R96 隔离件（2 件）

两件经 S4 返修复裁仍 FAIL，按流程移入隔离区，R97 由 S6 修复后重新登记。

## FC_DL_ComplianceRampProfileCalc.st（DL_Motion）
- 缺陷：R19-NF-IN，`fInPosBand` 未进非有限闸（L48-55），L60 只判 `<0.0`。
- 后果：`fInPosBand = +Inf` 时 `ABS(fTarget - _fOut) <= +Inf` 恒真 → `bInPos` 恒 TRUE，**误报到位（非安全侧）**。
- 修法：在非有限闸条件里追加 `OR (fInPosBand <> fInPosBand) OR ((fInPosBand - fInPosBand) <> 0.0)`，故障分支沿用现有 L56-58。

## FB_DL_OneHotSelectorSeq.st（DL_Base）
- 缺陷：R146-LIVELOCK，环形步进边界判据错（L146 配合 L103-110 环形标志、L140-145 MOD）。
- 后果：交叉区间 + 回绕（合法组态）静默卡死；nWidth=16 穷举 40 组，12 组步数=0、位号冻结起点，且不置故障码。
- 修法：环形模式把 `_nIdx > nEndBit` 换成「到达终点后继」：`nStop := (nEndBit ± 1)` 环形归一后判 `_nIdx = nStop`，其余分支体零变更。
- 注：该件其余修复（方向-区间一致性闸、出口位号上限改 nWidth-1）已生效且正确，仅环形边界一处未收口。
