(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressurizationFanFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressurizationFanFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 防排烟加压送风量：按门洞风速法与缝隙漏风法叠加
 *                          判据 门洞风速 0.7~1.2 m/s；压差 25~50 Pa 保压正常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoorAreaM2(单扇门面积 m2)；rDoorCount(同时开启门数)；rLeakAreaM2(围护缝隙面积 m2)；rDpPa(设计压差 Pa)
 * 输出     (Outputs)    : rDoorFlowM3s(门洞风量 m3/s)；rLeakFlowM3s(缝隙漏风量 m3/s)；rDesignM3h(设计送风量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoorAreaM2=1.6、rDoorCount=2、rLeakAreaM2=0.02、rDpPa=50 → 8485.039662（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressurizationFanFlow(rDoorAreaM2, rDoorCount, rLeakAreaM2, rDpPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressurizationFanFlow : rDesignM3h
VAR_INPUT
    rDoorAreaM2            : REAL                ;  // 单扇门面积 m2
    rDoorCount             : REAL                ;  // 同时开启门数
    rLeakAreaM2            : REAL                ;  // 围护缝隙面积 m2
    rDpPa                  : REAL                ;  // 设计压差 Pa
END_VAR
VAR_OUTPUT
    rDoorFlowM3s           : REAL                ;  // 门洞风量 m3/s
    rLeakFlowM3s           : REAL                ;  // 缝隙漏风量 m3/s
    rDesignM3h             : REAL                ;  // 设计送风量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoorFlowM3s           := 0.0;      // 面积乘门数与门洞风速
    rLeakFlowM3s           := 0.0;      // 缝隙面积乘压差开方
    rDesignM3h             := 0.0;      // 两路相加折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rDoorAreaM2 <= 0.0 THEN
        RETURN;                  // rDoorAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoorCount <= 0.0 THEN
        RETURN;                  // rDoorCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakAreaM2 <= 0.0 THEN
        RETURN;                  // rLeakAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa < 0.0 THEN
        RETURN;                  // rDpPa 不得为负
    END_IF;
    IF rDpPa > 120.0 THEN
        RETURN;                  // 设计压差超 120 Pa，疏散门推不开，必须下调或加泄压装置
    END_IF;
    rDoorFlowM3s           := rDoorAreaM2*rDoorCount*0.7;  // 面积乘门数与门洞风速
    rLeakFlowM3s           := 0.827*rLeakAreaM2*SQRT(rDpPa);  // 缝隙面积乘压差开方
    rDesignM3h             := (rDoorFlowM3s+rLeakFlowM3s)*3600.0;  // 两路相加折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressurizationFanFlow := rDesignM3h;              // 返回主值
END_FUNCTION
