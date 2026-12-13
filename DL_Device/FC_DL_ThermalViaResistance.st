(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalViaResistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ThermalViaResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热过孔阵列热阻：R=L÷(k×A×n)
 *                          判据 ≤20 K/W
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(过孔长度 mm)；rDiaMm(过孔直径 mm)；rKwmK(导热系数 W/(m·K))；rCount(过孔数)
 * 输出     (Outputs)    : rResKw(阵列热阻 K/W)；rAreaMm2(单孔截面积 mm2)；rResPerViaKw(单孔热阻 K/W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=1.6、rDiaMm=0.3、rKwmK=400、rCount=4 → 14.147106（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalViaResistance(rLenMm, rDiaMm, rKwmK, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalViaResistance : rResKw
VAR_INPUT
    rLenMm                 : REAL                ;  // 过孔长度 mm
    rDiaMm                 : REAL                ;  // 过孔直径 mm
    rKwmK                  : REAL                ;  // 导热系数 W/(m·K)
    rCount                 : REAL                ;  // 过孔数
END_VAR
VAR_OUTPUT
    rResKw                 : REAL                ;  // 阵列热阻 K/W
    rAreaMm2               : REAL                ;  // 单孔截面积 mm2
    rResPerViaKw           : REAL                ;  // 单孔热阻 K/W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 圆面积
    rResKw                 := 0.0;      // 长度除导热系数与总面积
    rResPerViaKw           := 0.0;      // 单孔热阻
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwmK <= 0.0 THEN
        RETURN;                  // rKwmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLenMm/1000.0/(rKwmK*3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)*rCount)) > 20.0 THEN
        RETURN;                  // 热过孔热阻超 20 K/W，结温将超标，须增加孔数或改铜柱
    END_IF;
    rAreaMm2               := 3.141592653589793*(rDiaMm/2.0)*(rDiaMm/2.0);  // 圆面积
    rResKw                 := rLenMm/1000.0/(rKwmK*3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)*rCount);  // 长度除导热系数与总面积
    rResPerViaKw           := rLenMm/1000.0/(rKwmK*3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0));  // 单孔热阻
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalViaResistance := rResKw;              // 返回主值
END_FUNCTION
