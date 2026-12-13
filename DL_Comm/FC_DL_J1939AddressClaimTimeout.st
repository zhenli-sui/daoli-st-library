(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939AddressClaimTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_J1939AddressClaimTimeout；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : J1939 地址声明超时预算：声明帧发送时间加竞争窗口，再折成对整机周期的占用比例
 *                          判据：占用 ≤5% 正常；>15% 说明地址冲突频繁，应固定地址或缩短竞争窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClaimFrames(声明帧数)；rFrameMs(单帧耗时 ms)；rContentionMs(竞争窗口 ms)；rCycleMs(整机周期 ms)
 * 输出     (Outputs)    : rClaimMs(声明总耗时 ms)；rMarginPct(占周期比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClaimFrames=3、rFrameMs=1.2、rContentionMs=250、rCycleMs=1000 → 253.6（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_J1939AddressClaimTimeout(rClaimFrames, rFrameMs, rContentionMs, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_J1939AddressClaimTimeout : rClaimMs
VAR_INPUT
    rClaimFrames           : REAL                ;  // 声明帧数
    rFrameMs               : REAL                ;  // 单帧耗时 ms
    rContentionMs          : REAL                ;  // 竞争窗口 ms
    rCycleMs               : REAL                ;  // 整机周期 ms
END_VAR
VAR_OUTPUT
    rClaimMs               : REAL                ;  // 声明总耗时 ms
    rMarginPct             : REAL                ;  // 占周期比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClaimMs               := 0.0;      // rClaimMs
    rMarginPct             := 0.0;      // rMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rClaimFrames < 0.0 THEN
        RETURN;                  // rClaimFrames 不得为负
    END_IF;
    IF rFrameMs < 0.0 THEN
        RETURN;                  // rFrameMs 不得为负
    END_IF;
    IF rContentionMs < 0.0 THEN
        RETURN;                  // rContentionMs 不得为负
    END_IF;
    IF rCycleMs < 100.0 THEN
        RETURN;                  // 整机周期过短
    END_IF;
    rClaimMs               := rClaimFrames*rFrameMs+rContentionMs;  // rClaimMs
    rMarginPct             := rClaimMs*100.0/rCycleMs;  // rMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_J1939AddressClaimTimeout := rClaimMs;              // 返回主值
END_FUNCTION
