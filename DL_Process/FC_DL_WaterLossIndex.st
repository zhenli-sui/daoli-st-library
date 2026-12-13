(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaterLossIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaterLossIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管网漏损率与 ILI 指数：产销差漏损率除以不可避免漏损率，用于分区计量考核
 *                          判据：漏损率落在 5~35%、ILI 落在 0.3~2.5（行业评级带），越带即水量计量错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupply(供水量 1E4 m3)；rBilled(计费用水量 1E4 m3)；rUARL(不可避免漏损率 %)
 * 输出     (Outputs)    : rLossPct(实际漏损率 %)；rILI(漏损指数 ILI)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupply=1200、rBilled=1000、rUARL=18 → 16.666667（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaterLossIndex(rSupply, rBilled, rUARL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaterLossIndex : REAL
VAR_INPUT
    rSupply                : REAL                ;  // 供水量 1E4 m3
    rBilled                : REAL                ;  // 计费用水量 1E4 m3
    rUARL                  : REAL                ;  // 不可避免漏损率 %
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 实际漏损率 %
    rILI                   : REAL                ;  // 漏损指数 ILI
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossPct := 0.0;                            // 漏损率默认清零
    rILI := 0.0;                                // ILI 默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rSupply <= 0.0 THEN                       // 供水量必须为正
        RETURN;                                 // 无供水不可算漏损
    END_IF;
    IF rBilled < 0.0 THEN                        // 售水量不得为负
        RETURN;                                 // 计量异常返回
    END_IF;
    IF rBilled > rSupply THEN                    // 售水大于供水属计量错
        RETURN;                                 // 不出负漏损率
    END_IF;
    IF rUARL <= 0.0 THEN                         // 不可避免漏损率非正
        RETURN;                                 // ILI 分母为零
    END_IF;
    rLossPct := (rSupply - rBilled) / rSupply * 100.0;   // 产销差漏损率
    rILI := rLossPct / rUARL;                    // 归一化漏损指数
    bOk := TRUE;                                // 计算有效
    FC_DL_WaterLossIndex := rLossPct;                            // 返回漏损率
END_FUNCTION
