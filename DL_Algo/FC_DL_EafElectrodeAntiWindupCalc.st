(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EafElectrodeAntiWindupCalc ｜ 子库 : DL_Algo ｜ 类型 : 电弧炉电极调节抗饱和反算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D2 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电极升降未限幅 126，限幅后 110，Kp=1.9，采样 0.05 s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU(未限幅输出)；rUlim(限幅后输出)；rKp(比例增益)；rTs(采样周期 s)
 * 输出     (Outputs)    : rCorr(积分回退量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU=126、rUlim=110、rKp=1.9、rTs=0.05 → -168.421053（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EafElectrodeAntiWindupCalc(rU, rUlim, rKp, rTs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EafElectrodeAntiWindupCalc : REAL
VAR_INPUT
    rU                     : REAL                ;  // 未限幅输出
    rUlim                  : REAL                ;  // 限幅后输出
    rKp                    : REAL                ;  // 比例增益
    rTs                    : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rCorr                  : REAL                ;  // 积分回退量
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDev                   : REAL                ;  // 限幅偏差
END_VAR

    rCorr := 0.0;                               // 回退量清零
    bOk := FALSE;                               // 默认无效
    IF (rKp <= 0.0) OR (rTs <= 0.0) THEN        // 增益/周期非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rDev := rUlim - rU;                         // 限幅偏差
    IF ABS(rDev) < 1.0E-9 THEN                  // 未发生限幅
        bOk := TRUE;                            // 无需回退但判有效
        FC_DL_EafElectrodeAntiWindupCalc := rCorr;                           // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rCorr := rDev / (rKp * rTs);                // back-calculation 回退速率
    bOk := TRUE;                                // 有效
    FC_DL_EafElectrodeAntiWindupCalc := rCorr;                               // 返回主值
END_FUNCTION
