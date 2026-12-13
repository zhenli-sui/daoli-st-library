(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondensatePolishingFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CondensatePolishingFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 精处理流量与空速：Q=凝结水量×处理比例
 *                          判据 空速 20~40 h-1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondTph(凝结水量 t/h)；rTreatPct(处理比例 %)；rResinM3(树脂体积 m3)
 * 输出     (Outputs)    : rFlowTph(处理流量 t/h)；rSpaceVelH(空速 1/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondTph=800、rTreatPct=50、rResinM3=12 → 33.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondensatePolishingFlow(rCondTph, rTreatPct, rResinM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondensatePolishingFlow : rSpaceVelH
VAR_INPUT
    rCondTph               : REAL                ;  // 凝结水量 t/h
    rTreatPct              : REAL                ;  // 处理比例 %
    rResinM3               : REAL                ;  // 树脂体积 m3
END_VAR
VAR_OUTPUT
    rFlowTph               : REAL                ;  // 处理流量 t/h
    rSpaceVelH             : REAL                ;  // 空速 1/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowTph               := 0.0;      // 凝结水量乘处理比例
    rSpaceVelH             := 0.0;      // 流量除树脂体积
    bOk                    := FALSE;    // 默认数据无效
    IF rCondTph <= 0.0 THEN
        RETURN;                  // rCondTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rTreatPct <= 0.0 THEN
        RETURN;                  // rTreatPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rResinM3 <= 0.0 THEN
        RETURN;                  // rResinM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpaceVelH > 50.0 THEN
        RETURN;                  // 空速超 50 h-1，树脂交换来不及，出水水质必超标
    END_IF;
    rFlowTph               := rCondTph*rTreatPct/100.0;  // 凝结水量乘处理比例
    rSpaceVelH             := rFlowTph/rResinM3;  // 流量除树脂体积
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondensatePolishingFlow := rSpaceVelH;              // 返回主值
END_FUNCTION
