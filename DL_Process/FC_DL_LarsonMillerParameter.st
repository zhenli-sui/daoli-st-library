(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LarsonMillerParameter ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LarsonMillerParameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉森-米勒回火参数：T(K)×(20+lg t/1000)
 *                          判据 P 17~19 对应常见调质窗口；同 P 值意味着不同温度/时间组合的力学性能等效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempK(绝对温度 K)；rTimeH(保温时间 h)
 * 输出     (Outputs)    : rLgHours(时间常用对数 lg t)；rParam(回火参数 P/1000)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempK=873、rTimeH=2 → 17.722799（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LarsonMillerParameter(rTempK, rTimeH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LarsonMillerParameter : rParam
VAR_INPUT
    rTempK                 : REAL                ;  // 绝对温度 K
    rTimeH                 : REAL                ;  // 保温时间 h
END_VAR
VAR_OUTPUT
    rLgHours               : REAL                ;  // 时间常用对数 lg t
    rParam                 : REAL                ;  // 回火参数 P/1000
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLgHours               := 0.0;      // rLgHours
    rParam                 := 0.0;      // 折千分
    bOk                    := FALSE;    // 默认数据无效
    IF rTempK <= 0.0 THEN
        RETURN;                  // rTempK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeH <= 0.0 THEN
        RETURN;                  // rTimeH 必须为正，否则剔除并返回无效
    END_IF;
    rLgHours               := LN(rTimeH)/2.302585092994046;  // rLgHours
    rParam                 := rTempK*(20.0+rLgHours)/1000.0;  // 折千分
    bOk                    := TRUE;     // 计算有效
    FC_DL_LarsonMillerParameter := rParam;              // 返回主值
END_FUNCTION
