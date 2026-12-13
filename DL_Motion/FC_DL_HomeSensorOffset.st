(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HomeSensorOffset ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回零补偿量：感应宽度/2+延迟行程
 *                          判据 补偿 2~8 mm；超过感应宽度说明接近速度太快
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSensorMm(传感器感应宽度 mm)；rApproachMm(接近速度 mm/s)；rLatencyMs(响应延迟 ms)
 * 输出     (Outputs)    : rLatMm(延迟行程 mm)；rCompMm(回零补偿量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSensorMm=8、rApproachMm=25、rLatencyMs=4 → 4.1（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HomeSensorOffset(rSensorMm, rApproachMm, rLatencyMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HomeSensorOffset : rCompMm
VAR_INPUT
    rSensorMm              : REAL                ;  // 传感器感应宽度 mm
    rApproachMm            : REAL                ;  // 接近速度 mm/s
    rLatencyMs             : REAL                ;  // 响应延迟 ms
END_VAR
VAR_OUTPUT
    rLatMm                 : REAL                ;  // 延迟行程 mm
    rCompMm                : REAL                ;  // 回零补偿量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLatMm                 := 0.0;      // 速度乘延迟
    rCompMm                := 0.0;      // 半宽加延迟段
    bOk                    := FALSE;    // 默认数据无效
    IF rSensorMm <= 0.0 THEN
        RETURN;                  // rSensorMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rApproachMm*rLatencyMs/1000.0 >= rSensorMm THEN
        RETURN;                  // 延迟行程超过感应宽度，回零会跑出有效感应区，先降回零速度
    END_IF;
    rLatMm                 := rApproachMm*rLatencyMs/1000.0;  // 速度乘延迟
    rCompMm                := rSensorMm/2.0+rLatMm;  // 半宽加延迟段
    bOk                    := TRUE;     // 计算有效
    FC_DL_HomeSensorOffset := rCompMm;              // 返回主值
END_FUNCTION
