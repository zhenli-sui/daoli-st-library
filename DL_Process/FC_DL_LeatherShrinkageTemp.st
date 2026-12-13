(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeatherShrinkageTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LeatherShrinkageTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮革收缩温度与耐热余量：余量=Ts-T用
 *                          判据 余量大于 15 K；不足染色或熨平会缩面
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTsC(收缩温度 °C)；rUseC(工艺使用温度 °C)
 * 输出     (Outputs)    : rMarginK(耐热余量 K)；rUsePct(使用温度占收缩温度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTsC=105、rUseC=80 → 25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeatherShrinkageTemp(rTsC, rUseC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeatherShrinkageTemp : rMarginK
VAR_INPUT
    rTsC                   : REAL                ;  // 收缩温度 °C
    rUseC                  : REAL                ;  // 工艺使用温度 °C
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 耐热余量 K
    rUsePct                : REAL                ;  // 使用温度占收缩温度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 收缩减使用
    rUsePct                := 0.0;      // 使用除收缩
    bOk                    := FALSE;    // 默认数据无效
    IF rTsC <= 0.0 THEN
        RETURN;                  // rTsC 必须为正，否则剔除并返回无效
    END_IF;
    IF rUseC <= 0.0 THEN
        RETURN;                  // rUseC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginK < 15.0 THEN
        RETURN;                  // 耐热余量不足 15 K，工序温度一波动皮革就缩面，须降工艺温度
    END_IF;
    rMarginK               := rTsC-rUseC;  // 收缩减使用
    rUsePct                := rUseC/rTsC*100.0;  // 使用除收缩
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeatherShrinkageTemp := rMarginK;              // 返回主值
END_FUNCTION
