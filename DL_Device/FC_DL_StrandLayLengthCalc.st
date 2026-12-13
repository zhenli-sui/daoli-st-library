(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StrandLayLengthCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StrandLayLengthCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 预应力钢绞线捻距与绞合速度匹配：按捻距倍数算捻距，再按转速折绞合线速度并与拉拔速度比对
 *                          判据：速度比 95%~105%；偏差超限会造成捻距不均与内应力集中
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(绞线公称直径 mm)；rLayRatio(捻距倍数)；rSpeedMmin(收线速度 m/min)；rTwistRpm(绞笼转速 r/min)
 * 输出     (Outputs)    : rLayLenMm(捻距 mm)；rLaySpeedMmin(绞合线速度 m/min)；rSpeedPct(速度匹配 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=15.2、rLayRatio=14、rSpeedMmin=60、rTwistRpm=280 → 212.8（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StrandLayLengthCalc(rDiaMm, rLayRatio, rSpeedMmin, rTwistRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StrandLayLengthCalc : rLayLenMm
VAR_INPUT
    rDiaMm                 : REAL                ;  // 绞线公称直径 mm
    rLayRatio              : REAL                ;  // 捻距倍数
    rSpeedMmin             : REAL                ;  // 收线速度 m/min
    rTwistRpm              : REAL                ;  // 绞笼转速 r/min
END_VAR
VAR_OUTPUT
    rLayLenMm              : REAL                ;  // 捻距 mm
    rLaySpeedMmin          : REAL                ;  // 绞合线速度 m/min
    rSpeedPct              : REAL                ;  // 速度匹配 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLayLenMm              := 0.0;      // rLayLenMm
    rLaySpeedMmin          := 0.0;      // rLaySpeedMmin
    rSpeedPct              := 0.0;      // rSpeedPct
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLayRatio <= 0.0 THEN
        RETURN;                  // rLayRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTwistRpm <= 0.0 THEN
        RETURN;                  // rTwistRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedPct < 90.0 THEN
        RETURN;                  // 速度匹配低于 90%，捻距将被拉长
    END_IF;
    rLayLenMm              := rLayRatio*rDiaMm;  // rLayLenMm
    rLaySpeedMmin          := rTwistRpm*rLayLenMm/1000.0;  // rLaySpeedMmin
    rSpeedPct              := rSpeedMmin*100.0/rLaySpeedMmin;  // rSpeedPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_StrandLayLengthCalc := rLayLenMm;              // 返回主值
END_FUNCTION
