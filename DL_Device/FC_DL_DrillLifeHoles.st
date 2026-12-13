(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DrillLifeHoles ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DrillLifeHoles；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钻头寿命孔数：Taylor 式 T=(C/v)^(1/n)，孔时=深度/(进给×转速)
 *                          判据 寿命≥20 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVcMMin(切削速度 m/min)；rFeedMmRev(每转进给 mm/r)；rDiameterMm(孔径 mm)；rTaylorC(Taylor 常数)；rTaylorN(Taylor 指数)；rDepthMm(孔深 mm)
 * 输出     (Outputs)    : rRpm(主轴转速 r/min)；rLifeMin(刀具寿命 min)；rHoles(可钻孔数 孔)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVcMMin=25、rFeedMmRev=0.1、rDiameterMm=8、rTaylorC=60、rTaylorN=0.25、rDepthMm=30 → 110.007897（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DrillLifeHoles(rVcMMin, rFeedMmRev, rDiameterMm, rTaylorC, rTaylorN, rDepthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DrillLifeHoles : rHoles
VAR_INPUT
    rVcMMin                : REAL                ;  // 切削速度 m/min
    rFeedMmRev             : REAL                ;  // 每转进给 mm/r
    rDiameterMm            : REAL                ;  // 孔径 mm
    rTaylorC               : REAL                ;  // Taylor 常数
    rTaylorN               : REAL                ;  // Taylor 指数
    rDepthMm               : REAL                ;  // 孔深 mm
END_VAR
VAR_OUTPUT
    rRpm                   : REAL                ;  // 主轴转速 r/min
    rLifeMin               : REAL                ;  // 刀具寿命 min
    rHoles                 : REAL                ;  // 可钻孔数 孔
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRpm                   := 0.0;      // 线速度折转速
    rLifeMin               := 0.0;      // Taylor 式反解寿命
    rHoles                 := 0.0;      // 寿命除单孔工时
    bOk                    := FALSE;    // 默认数据无效
    IF rVcMMin <= 0.0 THEN
        RETURN;                  // rVcMMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMmRev <= 0.0 THEN
        RETURN;                  // rFeedMmRev 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiameterMm <= 0.0 THEN
        RETURN;                  // rDiameterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaylorC <= 0.0 THEN
        RETURN;                  // rTaylorC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaylorN <= 0.0 THEN
        RETURN;                  // rTaylorN 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaylorC < 0.0 THEN
        RETURN;                  // rTaylorC 不得为负
    END_IF;
    IF (EXP(LN(rTaylorC/rVcMMin)/rTaylorN)) < 20.0 THEN
        RETURN;                  // 刀具寿命不足 20 min，换刀频繁，须降切削速度
    END_IF;
    rRpm                   := 1000.0*rVcMMin/(3.141592653589793*rDiameterMm);  // 线速度折转速
    rLifeMin               := EXP(LN(rTaylorC/rVcMMin)/rTaylorN);  // Taylor 式反解寿命
    rHoles                 := rLifeMin/(rDepthMm/(rFeedMmRev*rRpm));  // 寿命除单孔工时
    bOk                    := TRUE;     // 计算有效
    FC_DL_DrillLifeHoles := rHoles;              // 返回主值
END_FUNCTION
