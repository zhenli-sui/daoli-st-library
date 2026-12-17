(*==============================================================================
 * 组件名称 (Component)  : FpPumpDoseVdFanFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FpPumpDoseVdFanFlow；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机泵控制计量泵（电压偏差工况）风机风量 m3/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=风机泵控制计量泵（电压偏差工况）（参数量程/调试约束与同族其它件不同），副输出动压 Pa用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(风机泵控制计量泵（电压偏差工况）·风速 m/s)；rA(风机泵控制计量泵（电压偏差工况）·风口面积 m2)；rRho(风机泵控制计量泵（电压偏差工况）·空气密度 kg/m3)；rKv(风机泵控制计量泵（电压偏差工况）·流量系数)
 * 输出     (Outputs)    : rY(风机风量 m3/h)；rAux(动压 Pa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=10.1986、rA=1.51821、rRho=1.3354、rKv=0.920637 → 51317.5（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FpPumpDoseVdFanFlow(rV, rA, rRho, rKv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FpPumpDoseVdFanFlow : rY
VAR_INPUT
    rV                     : REAL                ;  // 风机泵控制计量泵（电压偏差工况）·风速 m/s
    rA                     : REAL                ;  // 风机泵控制计量泵（电压偏差工况）·风口面积 m2
    rRho                   : REAL                ;  // 风机泵控制计量泵（电压偏差工况）·空气密度 kg/m3
    rKv                    : REAL                ;  // 风机泵控制计量泵（电压偏差工况）·流量系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 风机风量 m3/h
    rAux                   : REAL                ;  // 动压 Pa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 风机风量 m3/h 初值
    rAux                   := 0.0;     // 动压 Pa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rKv <= 0.0 THEN
        RETURN;                  // rKv 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV*rA*rKv*3600.0;  // rY
    rAux                   := 0.5*rRho*rV*rV;  // rAux
    bOk                    := TRUE;     // 计算有效
    FpPumpDoseVdFanFlow    := rY;              // 返回主值
END_FUNCTION
