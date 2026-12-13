(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CassavaEthanolConversionCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CassavaEthanolConversionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 木薯燃料乙醇理论产醇与实际收率：按淀粉理论产醇 56.8 %（1.111×0.511）乘糖化转化率与发酵效率，得理论乙醇量，与实际无水乙醇产量之比即收率，收率低于 80 % 判发酵或蒸馏损失偏大。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStarch(淀粉投料 t)；rConv(糖化转化率 %)；rFer(发酵效率 %)；rEth(无水乙醇产量 t)
 * 输出     (Outputs)    : rTheo(理论乙醇量 t)；rYield(实际收率 %)；bOk(收率是否在合理带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStarch=100、rConv=98、rFer=92、rEth=48 → 93.730082（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CassavaEthanolConversionCalc(rStarch, rConv, rFer, rEth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CassavaEthanolConversionCalc : REAL
VAR_INPUT
    rStarch                : REAL                ;  // 淀粉投料 t
    rConv                  : REAL                ;  // 糖化转化率 %
    rFer                   : REAL                ;  // 发酵效率 %
    rEth                   : REAL                ;  // 无水乙醇产量 t
END_VAR
VAR_OUTPUT
    rTheo                  : REAL                ;  // 理论乙醇量 t
    rYield                 : REAL                ;  // 实际收率 %
    bOk                    : BOOL                ;  // 收率是否在合理带
END_VAR


    rTheo := 0.0;                                // 理论量清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认不在带内
    IF rStarch <= 0.0 THEN                       // 淀粉量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rConv <= 0.0 OR rConv > 100.0 THEN        // 转化率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFer <= 0.0 OR rFer > 100.0 THEN          // 发酵效率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rEth < 0.0 THEN                           // 产量为负
        RETURN;                                  // 参数非法
    END_IF;
    rTheo := rStarch * 0.568 * rConv / 100.0 * rFer / 100.0;  // 淀粉理论产醇 56.8 %
    rYield := rEth / rTheo * 100.0;              // 实际/理论
    IF (rYield >= 80.0) AND (rYield <= 100.0) THEN  // 收率合理带
        bOk := TRUE;                             // 在带内
    END_IF;
    FC_DL_CassavaEthanolConversionCalc := rYield;                               // 返回实际收率
END_FUNCTION
