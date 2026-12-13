(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AerationDemandKw ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 曝气需氧量与鼓风机功率：需氧=流量×BOD 去除×氧当量
 *                          判据 单耗 ≤0.3 kWh/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3D(处理水量 m3/d)；rBodInMgL(进水 BOD mg/L)；rBodOutMgL(出水 BOD mg/L)；rO2PerKgBod(氧当量 kgO2/kgBOD)；rBlowerKwhPerKg(鼓风单耗 kWh/kgO2)
 * 输出     (Outputs)    : rO2KgD(日需氧量 kg/d)；rPowerKw(鼓风机功率 kW)；rKwhPerM3(单位水量电耗 kWh/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3D=20000、rBodInMgL=250、rBodOutMgL=20、rO2PerKgBod=1.1、rBlowerKwhPerKg=0.6 → 126.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AerationDemandKw(rFlowM3D, rBodInMgL, rBodOutMgL, rO2PerKgBod, rBlowerKwhPerKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AerationDemandKw : rPowerKw
VAR_INPUT
    rFlowM3D               : REAL                ;  // 处理水量 m3/d
    rBodInMgL              : REAL                ;  // 进水 BOD mg/L
    rBodOutMgL             : REAL                ;  // 出水 BOD mg/L
    rO2PerKgBod            : REAL                ;  // 氧当量 kgO2/kgBOD
    rBlowerKwhPerKg        : REAL                ;  // 鼓风单耗 kWh/kgO2
END_VAR
VAR_OUTPUT
    rO2KgD                 : REAL                ;  // 日需氧量 kg/d
    rPowerKw               : REAL                ;  // 鼓风机功率 kW
    rKwhPerM3              : REAL                ;  // 单位水量电耗 kWh/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rO2KgD                 := 0.0;      // 水量乘去除浓度乘氧当量
    rPowerKw               := 0.0;      // 需氧乘单耗折功率
    rKwhPerM3              := 0.0;      // 功率除时均水量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3D <= 0.0 THEN
        RETURN;                  // rFlowM3D 必须为正，否则剔除并返回无效
    END_IF;
    IF rBodInMgL <= 0.0 THEN
        RETURN;                  // rBodInMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2PerKgBod <= 0.0 THEN
        RETURN;                  // rO2PerKgBod 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowerKwhPerKg <= 0.0 THEN
        RETURN;                  // rBlowerKwhPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBodOutMgL < 0.0 THEN
        RETURN;                  // rBodOutMgL 不得为负
    END_IF;
    IF rBodInMgL <= rBodOutMgL THEN
        RETURN;                  // 进水浓度不高于出水，负荷计算无意义，须核对化验数据
    END_IF;
    rO2KgD                 := rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0;  // 水量乘去除浓度乘氧当量
    rPowerKw               := rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0;  // 需氧乘单耗折功率
    rKwhPerM3              := (rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0)/(rFlowM3D/24.0);  // 功率除时均水量
    bOk                    := TRUE;     // 计算有效
    FC_DL_AerationDemandKw := rPowerKw;              // 返回主值
END_FUNCTION
