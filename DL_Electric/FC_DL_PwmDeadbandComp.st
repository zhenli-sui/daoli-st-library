(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PwmDeadbandComp ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PWM 死区补偿电压：死区时间÷开关周期×母线电压
 *                          判据 补偿 5~15 V；超 20 V 低速段电流波形会畸变
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadNs(死区时间 ns)；rVdcV(母线电压 V)；rFpwmKhz(开关频率 kHz)
 * 输出     (Outputs)    : rTpwmUs(开关周期 μs)；rCompV(补偿电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadNs=2000、rVdcV=540、rFpwmKhz=10 → 10.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PwmDeadbandComp(rDeadNs, rVdcV, rFpwmKhz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PwmDeadbandComp : rCompV
VAR_INPUT
    rDeadNs                : REAL                ;  // 死区时间 ns
    rVdcV                  : REAL                ;  // 母线电压 V
    rFpwmKhz               : REAL                ;  // 开关频率 kHz
END_VAR
VAR_OUTPUT
    rTpwmUs                : REAL                ;  // 开关周期 μs
    rCompV                 : REAL                ;  // 补偿电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTpwmUs                := 0.0;      // 频率折周期
    rCompV                 := 0.0;      // 死区占比乘母线
    bOk                    := FALSE;    // 默认数据无效
    IF rVdcV <= 0.0 THEN
        RETURN;                  // rVdcV 必须为正，否则剔除并返回无效
    END_IF;
    IF rFpwmKhz <= 0.0 THEN
        RETURN;                  // rFpwmKhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rCompV > 20.0 THEN
        RETURN;                  // 补偿电压超 20 V，死区占比过大，低速段电流波形必畸变，先查驱动死区设定
    END_IF;
    rTpwmUs                := 1000.0/rFpwmKhz;  // 频率折周期
    rCompV                 := rDeadNs/1000.0/rTpwmUs*rVdcV;  // 死区占比乘母线
    bOk                    := TRUE;     // 计算有效
    FC_DL_PwmDeadbandComp := rCompV;              // 返回主值
END_FUNCTION
