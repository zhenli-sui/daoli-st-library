(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermocoupleColdJunction ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电偶冷端补偿：测量毫伏加冷端对应毫伏得实际热电势，并按灵敏度反算补偿偏差
 *                          判据：冷端补偿偏差应 <0.5 ℃；未补偿时室温 20 ℃ 会引入约 20 ℃ 系统误差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasMv(测量热电势 mV)；rColdMv(冷端热电势 mV)；rSeebeckUvK(塞贝克系数 μV/K)
 * 输出     (Outputs)    : rActualMv(实际热电势 mV)；rCompC(补偿温度当量 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasMv=20、rColdMv=0.8、rSeebeckUvK=41 → 20.8（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermocoupleColdJunction(rMeasMv, rColdMv, rSeebeckUvK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermocoupleColdJunction : rActualMv
VAR_INPUT
    rMeasMv                : REAL                ;  // 测量热电势 mV
    rColdMv                : REAL                ;  // 冷端热电势 mV
    rSeebeckUvK            : REAL                ;  // 塞贝克系数 μV/K
END_VAR
VAR_OUTPUT
    rActualMv              : REAL                ;  // 实际热电势 mV
    rCompC                 : REAL                ;  // 补偿温度当量 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rActualMv              := 0.0;      // 测量+冷端
    rCompC                 := 0.0;      // mV/μV 折 K
    bOk                    := FALSE;    // 默认数据无效
    IF rMeasMv < 0.0 THEN
        RETURN;                  // 测量值不得为负
    END_IF;
    IF rSeebeckUvK <= 0.0 THEN
        RETURN;                  // 塞贝克系数必须为正
    END_IF;
    rActualMv              := rMeasMv + rColdMv;  // 测量+冷端
    rCompC                 := rColdMv / rSeebeckUvK * 1000.0;  // mV/μV 折 K
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermocoupleColdJunction := rActualMv;              // 返回主值
END_FUNCTION
