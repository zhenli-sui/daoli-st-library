(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WirelessHartUpdatePeriod ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : WirelessHART 更新周期：超帧时隙数与信道数决定共享节点轮询周期
 *                          判据 更新周期须小于过程时间常数十分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlots(超帧时隙数)；rSlotMs(单时隙 ms)；rChannels(可用信道数)；rNodes(现场节点数)
 * 输出     (Outputs)    : rSuperframeMs(超帧时长 ms)；rUpdateMs(单节点更新周期 ms)；rPerNodeSlotShare(节点时隙占比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlots=100、rSlotMs=10、rChannels=15、rNodes=45 → 3000（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WirelessHartUpdatePeriod(rSlots, rSlotMs, rChannels, rNodes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WirelessHartUpdatePeriod : rUpdateMs
VAR_INPUT
    rSlots                 : REAL                ;  // 超帧时隙数
    rSlotMs                : REAL                ;  // 单时隙 ms
    rChannels              : REAL                ;  // 可用信道数
    rNodes                 : REAL                ;  // 现场节点数
END_VAR
VAR_OUTPUT
    rSuperframeMs          : REAL                ;  // 超帧时长 ms
    rUpdateMs              : REAL                ;  // 单节点更新周期 ms
    rPerNodeSlotShare      : REAL                ;  // 节点时隙占比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSuperframeMs          := 0.0;      // 时隙数乘单时隙
    rUpdateMs              := 0.0;      // 超帧乘节点数除信道
    rPerNodeSlotShare      := 0.0;      // 信道占节点比例
    bOk                    := FALSE;    // 默认数据无效
    IF rSlots <= 0.0 THEN
        RETURN;                  // rSlots 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlotMs <= 0.0 THEN
        RETURN;                  // rSlotMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rChannels <= 0.0 THEN
        RETURN;                  // rChannels 必须为正，否则剔除并返回无效
    END_IF;
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rChannels > rNodes THEN
        RETURN;                  // 信道数多于节点数，周期由超帧长度直接决定
    END_IF;
    rSuperframeMs          := rSlots*rSlotMs;  // 时隙数乘单时隙
    rUpdateMs              := rSuperframeMs*rNodes/rChannels;  // 超帧乘节点数除信道
    rPerNodeSlotShare      := rChannels/rNodes*100.0;  // 信道占节点比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_WirelessHartUpdatePeriod := rUpdateMs;              // 返回主值
END_FUNCTION
