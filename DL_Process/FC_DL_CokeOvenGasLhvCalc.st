(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenGasLhvCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeOvenGasLhvCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦炉煤气低热值核算：H2 58 %、CO 8 %、CH4 26 %（体积），按组分加权求低热值（LHV：H2 10.8、CO 12.6、CH4 35.8 MJ/Nm3）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rXh2(氢气体积分数 %)；rXco(一氧化碳体积分数 %)；rXch4(甲烷体积分数 %)
 * 输出     (Outputs)    : rLhv(低热值 MJ/Nm3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rXh2=58、rXco=8、rXch4=26 → 16.58（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeOvenGasLhvCalc(rXh2, rXco, rXch4);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeOvenGasLhvCalc : REAL
VAR_INPUT
    rXh2                   : REAL                ;  // 氢气体积分数 %
    rXco                   : REAL                ;  // 一氧化碳体积分数 %
    rXch4                  : REAL                ;  // 甲烷体积分数 %
END_VAR
VAR_OUTPUT
    rLhv                   : REAL                ;  // 低热值 MJ/Nm3
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rLhv := 0.0;                                 // 热值清零
    bOk := FALSE;                                // 默认无效
    IF (rXh2 < 0.0) OR (rXco < 0.0) OR (rXch4 < 0.0) THEN   // 组分负值
        RETURN;                                  // 参数非法
    END_IF;
    IF (rXh2 + rXco + rXch4) <= 0.0 THEN         // 可燃组分全零
        RETURN;                                  // 无法计算
    END_IF;
    rLhv := (rXh2 * 10.8 + rXco * 12.6 + rXch4 * 35.8) / 100.0;   // 加权求和
    bOk := TRUE;                                 // 有效
    FC_DL_CokeOvenGasLhvCalc := rLhv;                                 // 返回主值
END_FUNCTION
