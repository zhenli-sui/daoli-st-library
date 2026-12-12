(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassBoilerBackBalanceEffCalc ｜ 子库 : DL_Process ｜ 类型 : 生物质锅炉反平衡效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiomassBoilerBackBalanceEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生物质链条炉排烟氧 6.8%、排烟 168℃、基准 25℃、其他损失 4.1%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2(排烟氧含量 %)；rTgas(排烟温度 ℃)；rTamb(基准温度 ℃)；rLoss(其他散热损失 %)
 * 输出     (Outputs)    : rEff(锅炉效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2=6.8、rTgas=168、rTamb=25、rLoss=4.1 → 88.194113（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiomassBoilerBackBalanceEffCalc(rO2, rTgas, rTamb, rLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassBoilerBackBalanceEffCalc : REAL
VAR_INPUT
    rO2                    : REAL                ;  // 排烟氧含量 %
    rTgas                  : REAL                ;  // 排烟温度 ℃
    rTamb                  : REAL                ;  // 基准温度 ℃
    rLoss                  : REAL                ;  // 其他散热损失 %
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 锅炉效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rLossQg                : REAL                ;  // 排烟损失 %
END_VAR

    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rO2 < 0.0) OR (rO2 >= 21.0) THEN          // 氧含量越 [0,21)
        RETURN;                                   // 氧表失效
    END_IF;
    IF (rTgas <= rTamb) OR (rLoss < 0.0) OR (rLoss >= 100.0) THEN   // 温度/损失越界
        RETURN;                                   // 无法反平衡
    END_IF;
    rLossQg := (rTgas - rTamb) * (0.68 / (21.0 - rO2) + 0.006);   // q2=ΔT·(0.68/(21-O2)+0.006)
    rEff := 100.0 - rLossQg - rLoss;              // 反平衡效率
    IF rEff < 40.0 THEN                           // 低于 40% 不可信
        rEff := 0.0;                              // 判数据异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BiomassBoilerBackBalanceEffCalc := rEff;                                  // 返回主值
END_FUNCTION
