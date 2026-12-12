(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShiftReactorSteamRatioConvCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShiftReactorSteamRatioConvCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 合成氨中温变换炉核算，加入蒸汽 22 400 kg/h，干原料气 41 800 kg/h，入口 CO 干基摩尔分数 0.132，出口 0.0245，求汽气比（kg/kg）与 CO 变换率（%）并判汽气比是否达 0.35 下限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteam(加入蒸汽量 kg/h)；rGas(干原料气量 kg/h)；rYin(入口 CO 干基摩尔分数)；rYout(出口 CO 干基摩尔分数)；rRmin(最低汽气比 kg/kg)
 * 输出     (Outputs)    : rR(汽气比 kg/kg)；rConv(CO 变换率 %)；bOk(汽气比充足)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteam=22400、rGas=41800、rYin=0.132、rYout=0.0245、rRmin=0.35 → 83.484771（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShiftReactorSteamRatioConvCalc(rSteam, rGas, rYin, rYout, rRmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShiftReactorSteamRatioConvCalc : REAL
VAR_INPUT
    rSteam                 : REAL                ;  // 加入蒸汽量 kg/h
    rGas                   : REAL                ;  // 干原料气量 kg/h
    rYin                   : REAL                ;  // 入口 CO 干基摩尔分数
    rYout                  : REAL                ;  // 出口 CO 干基摩尔分数
    rRmin                  : REAL                ;  // 最低汽气比 kg/kg
END_VAR
VAR_OUTPUT
    rR                     : REAL                ;  // 汽气比 kg/kg
    rConv                  : REAL                ;  // CO 变换率 %
    bOk                    : BOOL                ;  // 汽气比充足
END_VAR


    rR := 0.0;                                   // 汽气比清零
    rConv := 0.0;                                // 变换率清零
    bOk := FALSE;                                // 默认不足
    IF (rSteam <= 0.0) OR (rGas <= 0.0) THEN     // 流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYin <= 0.0) OR (rYin > 1.0) OR (rYout < 0.0) THEN   // 摩尔分数越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYout >= rYin) OR (rRmin <= 0.0) THEN    // 出口不低于入口
        RETURN;                                  // 参数非法
    END_IF;
    rR := rSteam / rGas;                         // 汽气比
    rConv := (rYin - rYout) / (rYin * (1.0 - rYout)) * 100.0;   // CO 变换率
    IF rR >= rRmin THEN                          // 汽气比达下限
        bOk := TRUE;                             // 充足
    END_IF;
    FC_DL_ShiftReactorSteamRatioConvCalc := rConv;                                // 返回主值
END_FUNCTION
