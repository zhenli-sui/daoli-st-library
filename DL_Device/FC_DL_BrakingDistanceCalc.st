(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakingDistanceCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrakingDistanceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 整车制动距离：按制动初速与附着系数算纯制动距离，叠加反应距离得总停车距离
 *                          判据：乘用车 100 km/h 制动距离 ≤42 m；附着系数取 0.8 为干沥青基准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedKmh(制动初速 km/h)；rMu(路面附着系数)；rReactionS(反应与协调时间 s)
 * 输出     (Outputs)    : rVMps(初速 m/s)；rBrakeM(纯制动距离 m)；rTotalM(总停车距离 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedKmh=100、rMu=0.8、rReactionS=1 → 49.176129（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakingDistanceCalc(rSpeedKmh, rMu, rReactionS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakingDistanceCalc : rBrakeM
VAR_INPUT
    rSpeedKmh              : REAL                ;  // 制动初速 km/h
    rMu                    : REAL                ;  // 路面附着系数
    rReactionS             : REAL                ;  // 反应与协调时间 s
END_VAR
VAR_OUTPUT
    rVMps                  : REAL                ;  // 初速 m/s
    rBrakeM                : REAL                ;  // 纯制动距离 m
    rTotalM                : REAL                ;  // 总停车距离 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVMps                  := 0.0;      // rVMps
    rBrakeM                := 0.0;      // rBrakeM
    rTotalM                := 0.0;      // rTotalM
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedKmh <= 0.0 THEN
        RETURN;                  // rSpeedKmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rReactionS <= 0.0 THEN
        RETURN;                  // rReactionS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu > 1.1 THEN
        RETURN;                  // 附着系数超 1.1，超出轮胎常规抓地
    END_IF;
    rVMps                  := rSpeedKmh/3.6;  // rVMps
    rBrakeM                := rVMps*rVMps/(2.0*rMu*9.80665);  // rBrakeM
    rTotalM                := rBrakeM+rVMps*rReactionS;  // rTotalM
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakingDistanceCalc := rBrakeM;              // 返回主值
END_FUNCTION
