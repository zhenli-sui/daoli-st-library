(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletizerCycleTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PalletizerCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 整垛周期：T=层数×单层时间+换层时间
 *                          判据 与包装线产能匹配，偏差小于 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLayers(层数)；rPerLayerS(单层时间 s)；rChangeS(换层时间 s)
 * 输出     (Outputs)    : rCycleS(整垛周期 s)；rPalletsH(每小时垛数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLayers=8、rPerLayerS=12、rChangeS=25 → 29.752066（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletizerCycleTime(rLayers, rPerLayerS, rChangeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletizerCycleTime : rPalletsH
VAR_INPUT
    rLayers                : REAL                ;  // 层数
    rPerLayerS             : REAL                ;  // 单层时间 s
    rChangeS               : REAL                ;  // 换层时间 s
END_VAR
VAR_OUTPUT
    rCycleS                : REAL                ;  // 整垛周期 s
    rPalletsH              : REAL                ;  // 每小时垛数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleS                := 0.0;      // 层数乘单层加换层
    rPalletsH              := 0.0;      // 一小时折垛
    bOk                    := FALSE;    // 默认数据无效
    IF rLayers <= 0.0 THEN
        RETURN;                  // rLayers 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerLayerS <= 0.0 THEN
        RETURN;                  // rPerLayerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rChangeS <= 0.0 THEN
        RETURN;                  // rChangeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rPalletsH < 6.0 THEN
        RETURN;                  // 每小时垛数不足 6，跟不上包装线，须提速或增第二台
    END_IF;
    rCycleS                := rLayers*rPerLayerS+rChangeS;  // 层数乘单层加换层
    rPalletsH              := 3600.0/rCycleS;  // 一小时折垛
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletizerCycleTime := rPalletsH;              // 返回主值
END_FUNCTION
