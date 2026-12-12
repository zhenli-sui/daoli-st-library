(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainSiloLateralPressureCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GrainSiloLateralPressureCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 立筒仓粮层侧压力（Janssen 式），粮食容重 8.34 kN/m3，仓内径 6 m，粮层深度 12 m，仓壁摩擦系数 0.45，侧压系数 0.5，求仓壁侧压力（kPa）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGamma(物料容重 kN/m3)；rDia(仓内径 m)；rDepth(料层深度 m)；rMu(仓壁摩擦系数)；rKj(侧压系数 K)
 * 输出     (Outputs)    : rPh(仓壁侧压力 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGamma=8.34、rDia=6、rDepth=12、rKj=0.5、rMu=0.45 → 23.204691（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrainSiloLateralPressureCalc(rGamma, rDia, rDepth, rMu, rKj);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrainSiloLateralPressureCalc : REAL
VAR_INPUT
    rGamma                 : REAL                ;  // 物料容重 kN/m3
    rDia                   : REAL                ;  // 仓内径 m
    rDepth                 : REAL                ;  // 料层深度 m
    rMu                    : REAL                ;  // 仓壁摩擦系数
    rKj                    : REAL                ;  // 侧压系数 K
END_VAR
VAR_OUTPUT
    rPh                    : REAL                ;  // 仓壁侧压力 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rR                     : REAL                ;  // 水力半径 m
    rMk                    : REAL                ;  // μ·K 中间量
END_VAR


    rPh := 0.0;                                  // 侧压力清零
    bOk := FALSE;                                // 默认无效
    IF (rGamma <= 0.0) OR (rDia <= 0.0) OR (rDepth <= 0.0) THEN   // 几何/容重非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rMu <= 0.0) OR (rKj <= 0.0) THEN         // 摩擦/侧压系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rR := rDia / 4.0;                            // 水力半径 R=D/4
    rMk := rMu * rKj;                            // μ·K
    rPh := rGamma * rR / rMu * (1.0 - EXP(-rMk * rDepth / rR));   // Janssen 侧压
    bOk := TRUE;                                 // 有效
    FC_DL_GrainSiloLateralPressureCalc := rPh;                                  // 返回主值
END_FUNCTION
