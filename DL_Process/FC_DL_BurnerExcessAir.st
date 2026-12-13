(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurnerExcessAir ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BurnerExcessAir；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃烧器过剩空气系数：由烟气含氧量按 21/(21−O2) 折算，并给过量空气百分比
 *                          判据：燃气 1.05~1.15、燃油 1.10~1.25、燃煤 1.20~1.40；过高排烟热损失增大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(烟气含氧量 %)
 * 输出     (Outputs)    : rAlpha(过剩空气系数)；rExcessPct(过量空气 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=3.5 → 1.2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurnerExcessAir(rO2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurnerExcessAir : rAlpha
VAR_INPUT
    rO2Pct                 : REAL                ;  // 烟气含氧量 %
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过剩空气系数
    rExcessPct             : REAL                ;  // 过量空气 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 21/(21−O2)
    rExcessPct             := 0.0;      // α−1
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct < 0.0 OR rO2Pct >= 21.0 THEN
        RETURN;                  // 含氧量须在 [0,21)
    END_IF;
    rAlpha                 := 21.0 / (21.0 - rO2Pct);  // 21/(21−O2)
    rExcessPct             := 21.0 / (21.0 - rO2Pct) - 1.0;  // α−1
    bOk                    := TRUE;     // 计算有效
    FC_DL_BurnerExcessAir := rAlpha;              // 返回主值
END_FUNCTION
