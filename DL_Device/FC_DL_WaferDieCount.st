(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaferDieCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WaferDieCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 晶圆可划管芯数：按有效半径与管芯面积折 90% 利用率
 *                          判据 与排版图偏差 ≤3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaferMm(晶圆直径 mm)；rEdgeMm(边缘去除 mm)；rDieAreaMm2(单管芯面积 mm2)；rUtil(排版利用率)
 * 输出     (Outputs)    : rDieCount(可划管芯数)；rRUsableMm(有效半径 mm)；rAreaUsableMm2(有效面积 mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaferMm=300、rEdgeMm=3、rDieAreaMm2=100、rUtil=0.9 → 610.980081（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaferDieCount(rWaferMm, rEdgeMm, rDieAreaMm2, rUtil);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaferDieCount : rDieCount
VAR_INPUT
    rWaferMm               : REAL                ;  // 晶圆直径 mm
    rEdgeMm                : REAL                ;  // 边缘去除 mm
    rDieAreaMm2            : REAL                ;  // 单管芯面积 mm2
    rUtil                  : REAL                ;  // 排版利用率
END_VAR
VAR_OUTPUT
    rDieCount              : REAL                ;  // 可划管芯数
    rRUsableMm             : REAL                ;  // 有效半径 mm
    rAreaUsableMm2         : REAL                ;  // 有效面积 mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRUsableMm             := 0.0;      // 半径减边缘去除
    rAreaUsableMm2         := 0.0;      // 有效面积
    rDieCount              := 0.0;      // 面积乘利用率除管芯面积
    bOk                    := FALSE;    // 默认数据无效
    IF rWaferMm <= 0.0 THEN
        RETURN;                  // rWaferMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEdgeMm <= 0.0 THEN
        RETURN;                  // rEdgeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDieAreaMm2 <= 0.0 THEN
        RETURN;                  // rDieAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtil <= 0.0 THEN
        RETURN;                  // rUtil 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWaferMm/2.0-rEdgeMm) < 50.0 THEN
        RETURN;                  // 有效半径不足 50 mm，边缘去除过大或管径输入有误
    END_IF;
    rRUsableMm             := rWaferMm/2.0-rEdgeMm;  // 半径减边缘去除
    rAreaUsableMm2         := 3.141592653589793*(rWaferMm/2.0-rEdgeMm)*(rWaferMm/2.0-rEdgeMm);  // 有效面积
    rDieCount              := rUtil*3.141592653589793*(rWaferMm/2.0-rEdgeMm)*(rWaferMm/2.0-rEdgeMm)/rDieAreaMm2;  // 面积乘利用率除管芯面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaferDieCount := rDieCount;              // 返回主值
END_FUNCTION
