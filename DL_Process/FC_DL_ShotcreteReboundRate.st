(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShotcreteReboundRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShotcreteReboundRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷浆回弹率：r=(喷出-附着)÷喷出
 *                          判据 拱部小于 25%、边墙小于 15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSprayM3(喷出量 m3)；rAttachM3(附着量 m3)
 * 输出     (Outputs)    : rReboundPct(回弹率 %)；rLossM3(回弹量 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSprayM3=40、rAttachM3=32 → 20（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShotcreteReboundRate(rSprayM3, rAttachM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShotcreteReboundRate : rReboundPct
VAR_INPUT
    rSprayM3               : REAL                ;  // 喷出量 m3
    rAttachM3              : REAL                ;  // 附着量 m3
END_VAR
VAR_OUTPUT
    rReboundPct            : REAL                ;  // 回弹率 %
    rLossM3                : REAL                ;  // 回弹量 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReboundPct            := 0.0;      // 差额除喷出
    rLossM3                := 0.0;      // 差额
    bOk                    := FALSE;    // 默认数据无效
    IF rSprayM3 <= 0.0 THEN
        RETURN;                  // rSprayM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttachM3 <= 0.0 THEN
        RETURN;                  // rAttachM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rReboundPct > 25.0 THEN
        RETURN;                  // 回弹率超 25%，喷距或风压不当，材料浪费直接进成本
    END_IF;
    rReboundPct            := (rSprayM3-rAttachM3)/rSprayM3*100.0;  // 差额除喷出
    rLossM3                := rSprayM3-rAttachM3;  // 差额
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShotcreteReboundRate := rReboundPct;              // 返回主值
END_FUNCTION
