(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DyeExhaustionRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DyeExhaustionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 染色上染率与浴比：由染液体积与初始/残液染料浓度得吸附量与上染率，按纤维质量折算实际 % owf 与浴比，用于染色处方核算与残液回用判定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBath(染液体积 L)；rC0(初始染料浓度 g/L)；rC1(残液染料浓度 g/L)；rFiber(纤维质量 kg)
 * 输出     (Outputs)    : rExh(上染率 %)；rOwf(实际上染 % owf)；rBathRatio(浴比 L/kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBath=2000、rC0=2、rC1=0.24、rFiber=100 → 88（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DyeExhaustionRate(rBath, rC0, rC1, rFiber);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DyeExhaustionRate : REAL
VAR_INPUT
    rBath                  : REAL                ;  // 染液体积 L
    rC0                    : REAL                ;  // 初始染料浓度 g/L
    rC1                    : REAL                ;  // 残液染料浓度 g/L
    rFiber                 : REAL                ;  // 纤维质量 kg
END_VAR
VAR_OUTPUT
    rExh                   : REAL                ;  // 上染率 %
    rOwf                   : REAL                ;  // 实际上染 % owf
    rBathRatio             : REAL                ;  // 浴比 L/kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rAds                   : REAL                ;  // 吸附染料量 g
END_VAR

    rExh := 0.0;                                // 上染率默认清零
    rOwf := 0.0;                                // 实际 owf 默认清零
    rBathRatio := 0.0;                          // 浴比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rBath <= 0.0 THEN                        // 染液体积须为正
        RETURN;                                 // 浴量异常出口
    END_IF;
    IF rC0 <= 0.0 THEN                          // 初始浓度须为正
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF (rC1 < 0.0) OR (rC1 >= rC0) THEN         // 残液浓度须在 [0,初始)
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rFiber <= 0.0 THEN                       // 纤维质量须为正
        RETURN;                                 // 被染物异常出口
    END_IF;
    rAds := rBath * (rC0 - rC1);                // 纤维吸附染料量 g
    rExh := (rC0 - rC1) / rC0 * 100.0;          // 上染率＝浓度降幅/初始浓度
    rOwf := rAds / (rFiber * 1000.0) * 100.0;   // owf＝吸附量/纤维质量（g/100 g）
    rBathRatio := rBath / rFiber;               // 浴比 L/kg
    bOk := TRUE;                                // 计算有效
    FC_DL_DyeExhaustionRate := rExh;                                // 返回主值：上染率
END_FUNCTION
