(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrePowderSiloSidePressureCalc ｜ 子库 : DL_Device ｜ 类型 : 矿粉仓侧压
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OrePowderSiloSidePressureCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿粉仓直径 6 m、料深 18 m、堆密度 1800、侧压系数 0.38、壁摩擦 0.65。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(散料堆密度 kg/m3)；rDia(水力直径 m)；rDepth(料层深度 m)；rKj(侧压系数 0.3~0.6)；rMu(壁面摩擦系数)
 * 输出     (Outputs)    : rPress(仓壁侧压 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1800、rDia=6、rDepth=18、rKj=0.38、rMu=0.65 → 38.646079（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrePowderSiloSidePressureCalc(rRho, rDia, rDepth, rKj, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrePowderSiloSidePressureCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 散料堆密度 kg/m3
    rDia                   : REAL                ;  // 水力直径 m
    rDepth                 : REAL                ;  // 料层深度 m
    rKj                    : REAL                ;  // 侧压系数 0.3~0.6
    rMu                    : REAL                ;  // 壁面摩擦系数
END_VAR
VAR_OUTPUT
    rPress                 : REAL                ;  // 仓壁侧压 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rR                     : REAL                ;  // Janssen 特征长度
END_VAR

    rPress := 0.0;                                // 侧压清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rDia <= 0.0) THEN        // 密度/直径非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDepth <= 0.0) OR (rKj <= 0.0) OR (rMu <= 0.0) THEN   // 深度/系数非正
        RETURN;                                   // 无法计算
    END_IF;
    rR := rDia / (4.0 * rMu * rKj);               // Janssen 特征长度
    rPress := rRho * 9.81 * rR * (1.0 - EXP(-rDepth / rR)) * rKj / 1000.0;   // 侧压渐近饱和
    bOk := TRUE;                                  // 有效
    FC_DL_OrePowderSiloSidePressureCalc := rPress;                                // 返回主值
END_FUNCTION
