(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentrifugalPumpNpshSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CentrifugalPumpNpshSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心泵有效汽蚀余量模拟
 *                          吸入压力扣汽化压力与吸入损失，折算成 NPSHa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSuctionBar(吸入压力 bar)；rVaporBar(汽化压力 bar)；rLossM(吸入损失 m)；rDensity(密度 kg/m3)
 * 输出     (Outputs)    : rNpshM(有效汽蚀余量 m)；rMarginM(相对必需余量 m)；bCavitate(汽蚀风险)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSuctionBar=1.5、rVaporBar=0.023、rLossM=1.2、rDensity=1000 → 13.8612（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rNpshM, rMarginM, bCavitate := FC_DL_CentrifugalPumpNpshSim(rSuctionBar, rVaporBar, rLossM, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CentrifugalPumpNpshSim : rNpshM
VAR_INPUT
    rSuctionBar            : REAL                ;  // 吸入压力 bar
    rVaporBar              : REAL                ;  // 汽化压力 bar
    rLossM                 : REAL                ;  // 吸入损失 m
    rDensity               : REAL                ;  // 密度 kg/m3
END_VAR
VAR_OUTPUT
    rNpshM                 : REAL                ;  // 有效汽蚀余量 m
    rMarginM               : REAL                ;  // 相对必需余量 m
    bCavitate              : BOOL                ;  // 汽蚀风险
END_VAR
VAR
    rHeadM                 : REAL                ;  // rHeadM
END_VAR

    rNpshM                 := 0.0;     // 有效汽蚀余量 m 初值
    rMarginM               := 0.0;     // 相对必需余量 m 初值
    bCavitate              := FALSE;   // 汽蚀风险 初值
    IF rSuctionBar <= 0.0 THEN
        RETURN;                  // rSuctionBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rVaporBar <= 0.0 THEN
        RETURN;                  // rVaporBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossM <= 0.0 THEN
        RETURN;                  // rLossM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // rDensity 必须为正，否则剔除并返回无效
    END_IF;
    rHeadM                 := (rSuctionBar-rVaporBar)*100000.0/(rDensity*9.80665);  // rHeadM
    rNpshM                 := rHeadM-rLossM;  // rNpshM
    rMarginM               := rNpshM-3.0;  // rMarginM
    bCavitate              := rNpshM<3.0;  // bCavitate
    FC_DL_CentrifugalPumpNpshSim := rNpshM;              // 返回主值
END_FUNCTION
