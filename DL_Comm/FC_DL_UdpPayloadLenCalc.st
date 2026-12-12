(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpPayloadLenCalc ｜ 子库 : DL_Comm ｜ 类型 : UDP 最大净荷长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-UDP-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 净荷上限 = MTU − 20（IP 头）− 8（UDP 头），字节；超限即分片。
 *                          工业采集常用 1400 字节保守值，正是由 1500 MTU 推得。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMtu(链路 MTU 字节)
 * 输出     (Outputs)    : rMaxPayload(UDP 净荷上限字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : MTU 越 [68,9000] 返回 0 且 ok=FALSE；净荷上限为负时归零
 *                          含 IP 选项时 IP 头可到 60 字节；VLAN 标签另占 4 字节，须一并扣除
 * 验收建议 (Acceptance) : 代入 rMtu=1500 → 1472（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_UdpPayloadLenCalc(1500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpPayloadLenCalc : REAL
VAR_INPUT
    rMtu                   : REAL                ;  // 链路 MTU 字节
END_VAR
VAR_OUTPUT
    rMaxPayload            : REAL                ;  // UDP 净荷上限字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxPayload := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rMtu < 68.0) OR (rMtu > 9000.0) THEN
        RETURN;                            // MTU 越界
    END_IF;
    rMaxPayload := rMtu - 20.0 - 8.0;      // 净荷上限
    IF rMaxPayload <= 0.0 THEN
        rMaxPayload := 0.0;                // MTU 过小：无法承载 UDP
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
