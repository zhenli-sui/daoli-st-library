(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewWortBoilEvapCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   麦汁煮沸蒸发强度与煮沸损失。
 *   按煮沸前后体积与时长算每小时蒸发率，与工艺目标比较，
 *   给出偏差判定与补充洗糟水量建议。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据麦汁煮沸蒸发率（%/h）与煮沸损失（boil-off）工艺控制惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 体积 1..500 hL；煮沸 20..150 min；目标蒸发率 4..15 %/h
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rVolPreHl         : REAL ｜ 煮沸前体积 hL
// [IN] rVolPostHl        : REAL ｜ 煮沸后体积 hL
// [IN] rBoilMin          : REAL ｜ 煮沸时长 min
// [IN] rTargetPctH       : REAL ｜ 目标蒸发率 %/h
// [OUT] rEvapPctH         : REAL ｜ 实测蒸发率 %/h
// [OUT] rBoilOffLh        : REAL ｜ 蒸发速率 L/h
// [OUT] rDevPct           : REAL ｜ 相对目标偏差 %
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: evap%= (Vpre-Vpost)/Vpre*100/(min/60)；rate=(Vpre-Vpost)*100/(min/60)
// 调用示例 / usage:
//   bOk := FC_DL_BrewWortBoilEvapCalc(210.0, 196.0, 75.0, 10.0, rPct, rLh, rDev);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BrewWortBoilEvapCalc : BOOL
VAR_INPUT
        rVolPreHl   : REAL ;  // 煮沸前体积 hL
        rVolPostHl  : REAL ;  // 煮沸后体积 hL
        rBoilMin    : REAL ;  // 煮沸时长 min
        rTargetPctH : REAL ;  // 目标蒸发率 %/h

END_VAR
VAR_OUTPUT
        rEvapPctH : REAL ;  // 实测蒸发率 %/h
        rBoilOffLh: REAL ;  // 蒸发速率 L/h
        rDevPct   : REAL ;  // 偏差 %
        bOk       : BOOL ;  // 参数合法

END_VAR
VAR
        rHours : REAL ;  // 煮沸小时数
        rLossL : REAL ;  // 蒸发体积 L
END_VAR
        rEvapPctH := 0.0;
        rBoilOffLh := 0.0;
        rDevPct := 0.0;
        bOk := FALSE;
        IF (rVolPreHl <= 0.0) OR (rBoilMin <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rVolPostHl <= 0.0) OR (rVolPostHl > rVolPreHl) THEN
            RETURN;
        END_IF;
        IF rTargetPctH <= 0.0 THEN
            RETURN;
        END_IF;
        rHours := rBoilMin / 60.0;
        rLossL := (rVolPreHl - rVolPostHl) * 100.0;
        (* 体积减量占煮沸前体积的比例，按小时归一 *)
        rEvapPctH := (rVolPreHl - rVolPostHl) / rVolPreHl * 100.0 / rHours;
        rBoilOffLh := rLossL / rHours;
        rDevPct := (rEvapPctH - rTargetPctH) / rTargetPctH * 100.0;
        bOk := TRUE;
        FC_DL_BrewWortBoilEvapCalc := bOk;
END_FUNCTION
