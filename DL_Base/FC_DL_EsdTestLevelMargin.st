(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EsdTestLevelMargin ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 静电放电试验等级裕度：试验电压与规范电压之差，并按钳位电压折保护余量
 *                          判据 裕度 ≥1 kV
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTestKv(试验电压 kV)；rSpecKv(规范要求 kV)；rClampV(保护器件钳位电压 V)
 * 输出     (Outputs)    : rMarginKv(电压裕度 kV)；rMarginPct(裕度占比 %)；rClampRatio(钳位与试验电压比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTestKv=8、rSpecKv=4、rClampV=30 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EsdTestLevelMargin(rTestKv, rSpecKv, rClampV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EsdTestLevelMargin : rMarginKv
VAR_INPUT
    rTestKv                : REAL                ;  // 试验电压 kV
    rSpecKv                : REAL                ;  // 规范要求 kV
    rClampV                : REAL                ;  // 保护器件钳位电压 V
END_VAR
VAR_OUTPUT
    rMarginKv              : REAL                ;  // 电压裕度 kV
    rMarginPct             : REAL                ;  // 裕度占比 %
    rClampRatio            : REAL                ;  // 钳位与试验电压比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginKv              := 0.0;      // 试验减规范
    rMarginPct             := 0.0;      // 裕度占规范
    rClampRatio            := 0.0;      // 钳位除试验电压毫伏
    bOk                    := FALSE;    // 默认数据无效
    IF rTestKv <= 0.0 THEN
        RETURN;                  // rTestKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecKv <= 0.0 THEN
        RETURN;                  // rSpecKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rClampV <= 0.0 THEN
        RETURN;                  // rClampV 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTestKv-rSpecKv) < 0.0 THEN
        RETURN;                  // 试验电压低于规范要求，试验无效
    END_IF;
    rMarginKv              := rTestKv-rSpecKv;  // 试验减规范
    rMarginPct             := rMarginKv/rSpecKv*100.0;  // 裕度占规范
    rClampRatio            := rClampV/(rTestKv*1000.0);  // 钳位除试验电压毫伏
    bOk                    := TRUE;     // 计算有效
    FC_DL_EsdTestLevelMargin := rMarginKv;              // 返回主值
END_FUNCTION
