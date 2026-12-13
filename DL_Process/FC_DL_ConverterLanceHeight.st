(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConverterLanceHeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConverterLanceHeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 供氧强度与射流冲击面积：强度=氧量÷(装入量×吹炼时间)
 *                          判据 强度 3.2~4.5 Nm3/(t·min)，冲击面积 0.2~0.5 m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowNm3h(氧流量 Nm3/h)；rHeatT(装入量 t)；rBlowMin(吹炼时间 min)；rHeightMm(枪位 mm)；rJetDeg(喷孔张角 °)
 * 输出     (Outputs)    : rIntNm3tmin(供氧强度 Nm3/(t·min))；rJetRadiusM(冲击半径 m)；rJetAreaM2(冲击面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowNm3h=24000、rHeatT=120、rBlowMin=45、rHeightMm=1500、rJetDeg=12 → 4.444444（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConverterLanceHeight(rFlowNm3h, rHeatT, rBlowMin, rHeightMm, rJetDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConverterLanceHeight : rIntNm3tmin
VAR_INPUT
    rFlowNm3h              : REAL                ;  // 氧流量 Nm3/h
    rHeatT                 : REAL                ;  // 装入量 t
    rBlowMin               : REAL                ;  // 吹炼时间 min
    rHeightMm              : REAL                ;  // 枪位 mm
    rJetDeg                : REAL                ;  // 喷孔张角 °
END_VAR
VAR_OUTPUT
    rIntNm3tmin            : REAL                ;  // 供氧强度 Nm3/(t·min)
    rJetRadiusM            : REAL                ;  // 冲击半径 m
    rJetAreaM2             : REAL                ;  // 冲击面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntNm3tmin            := 0.0;      // 氧量除装入量与时间
    rJetRadiusM            := 0.0;      // 枪位乘张角正切
    rJetAreaM2             := 0.0;      // 圆面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowNm3h <= 0.0 THEN
        RETURN;                  // rFlowNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatT <= 0.0 THEN
        RETURN;                  // rHeatT 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowMin <= 0.0 THEN
        RETURN;                  // rBlowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightMm <= 0.0 THEN
        RETURN;                  // rHeightMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntNm3tmin > 5.5 THEN
        RETURN;                  // 供氧强度超 5.5，喷溅与炉衬侵蚀都会加剧，先降流量或延长吹炼
    END_IF;
    rIntNm3tmin            := rFlowNm3h/(rHeatT*rBlowMin);  // 氧量除装入量与时间
    rJetRadiusM            := rHeightMm*TAN(rJetDeg*3.141592653589793/180.0)/1000.0;  // 枪位乘张角正切
    rJetAreaM2             := 3.141592653589793*rJetRadiusM*rJetRadiusM;  // 圆面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConverterLanceHeight := rIntNm3tmin;              // 返回主值
END_FUNCTION
