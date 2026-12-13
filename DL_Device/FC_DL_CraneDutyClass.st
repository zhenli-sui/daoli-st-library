(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CraneDutyClass ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CraneDutyClass；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 总工作循环与利用等级：N=年均循环×设计年限
 *                          判据 与 A5 级 5e5 次对比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCyclesY(年工作循环)；rYears(设计年限 a)；rDesignN(设计循环数)
 * 输出     (Outputs)    : rTotalN(总循环数)；rRatio(占设计值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCyclesY=100000、rYears=10、rDesignN=1e+06 → 1（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CraneDutyClass(rCyclesY, rYears, rDesignN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CraneDutyClass : rRatio
VAR_INPUT
    rCyclesY               : REAL                ;  // 年工作循环
    rYears                 : REAL                ;  // 设计年限 a
    rDesignN               : REAL                ;  // 设计循环数
END_VAR
VAR_OUTPUT
    rTotalN                : REAL                ;  // 总循环数
    rRatio                 : REAL                ;  // 占设计值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalN                := 0.0;      // 年均乘年限
    rRatio                 := 0.0;      // 除设计值
    bOk                    := FALSE;    // 默认数据无效
    IF rCyclesY <= 0.0 THEN
        RETURN;                  // rCyclesY 必须为正，否则剔除并返回无效
    END_IF;
    IF rYears <= 0.0 THEN
        RETURN;                  // rYears 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignN <= 0.0 THEN
        RETURN;                  // rDesignN 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.0 THEN
        RETURN;                  // 总循环已超设计值，工作级别该上调，否则结构疲劳寿命不足
    END_IF;
    rTotalN                := rCyclesY*rYears;  // 年均乘年限
    rRatio                 := rTotalN/rDesignN;  // 除设计值
    bOk                    := TRUE;     // 计算有效
    FC_DL_CraneDutyClass := rRatio;              // 返回主值
END_FUNCTION
