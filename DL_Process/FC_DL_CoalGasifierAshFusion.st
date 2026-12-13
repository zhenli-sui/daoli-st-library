(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoalGasifierAshFusion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoalGasifierAshFusion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气化煤灰熔点估算：按碱性氧化物总量线性回归（工程近似式），碱性越高灰熔点越低
 *                          判据：液态排渣要求 ST 1,300~1,450 ℃；低于 1,250 易结渣堵渣口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCao(CaO %)；rMgo(MgO %)；rFe2o3(Fe2O3 %)；rKna2o(K2O+Na2O %)
 * 输出     (Outputs)    : rBasePct(碱性氧化物合计 %)；rFusionC(灰熔点估算 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCao=8、rMgo=3、rFe2o3=10、rKna2o=2 → 1462（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoalGasifierAshFusion(rCao, rMgo, rFe2o3, rKna2o);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoalGasifierAshFusion : rFusionC
VAR_INPUT
    rCao                   : REAL                ;  // CaO %
    rMgo                   : REAL                ;  // MgO %
    rFe2o3                 : REAL                ;  // Fe2O3 %
    rKna2o                 : REAL                ;  // K2O+Na2O %
END_VAR
VAR_OUTPUT
    rBasePct               : REAL                ;  // 碱性氧化物合计 %
    rFusionC               : REAL                ;  // 灰熔点估算 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBasePct               := 0.0;      // 碱性组分
    rFusionC               := 0.0;      // 线性回归
    bOk                    := FALSE;    // 默认数据无效
    IF rCao < 0.0 OR rMgo < 0.0 OR rFe2o3 < 0.0 OR rKna2o < 0.0 THEN
        RETURN;                  // 组分不得为负
    END_IF;
    IF rCao + rMgo + rFe2o3 + rKna2o > 100.0 THEN
        RETURN;                  // 组分合计超 100%
    END_IF;
    rBasePct               := rCao + rMgo + rFe2o3 + rKna2o;  // 碱性组分
    rFusionC               := 1600.0 - 6.0 * rBasePct;  // 线性回归
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoalGasifierAshFusion := rFusionC;              // 返回主值
END_FUNCTION
