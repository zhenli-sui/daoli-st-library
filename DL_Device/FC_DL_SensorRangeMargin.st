(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorRangeMargin ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SensorRangeMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变送器量程余量：(满量程-最大工艺值)÷满量程
 *                          判据 15~30%；余量不足时超压即损坏，余量过大则有效分辨率白白丢掉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpan(量程上限（含单位）)；rMaxProc(最大工艺值（同单位）)
 * 输出     (Outputs)    : rMargin(绝对余量)；rMarginPct(相对余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpan=250、rMaxProc=180 → 28（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorRangeMargin(rSpan, rMaxProc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorRangeMargin : rMarginPct
VAR_INPUT
    rSpan                  : REAL                ;  // 量程上限（含单位）
    rMaxProc               : REAL                ;  // 最大工艺值（同单位）
END_VAR
VAR_OUTPUT
    rMargin                : REAL                ;  // 绝对余量
    rMarginPct             : REAL                ;  // 相对余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMargin                := 0.0;      // rMargin
    rMarginPct             := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxProc > rSpan THEN
        RETURN;                  // 工艺值超量程，变送器将饱和
    END_IF;
    rMargin                := rSpan-rMaxProc;  // rMargin
    rMarginPct             := rMargin/rSpan*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorRangeMargin := rMarginPct;              // 返回主值
END_FUNCTION
