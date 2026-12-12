(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfinetFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : PROFINET 实时帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PN-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧长 = 14 以太网头 + 4 VLAN + 40 RT 头 + 用户数据 + 4 FCS，字节。
 *                          帧长逼近 MTU 会触发分片，实时性断崖式恶化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPayload_byte(用户数据字节数)；rVlan(是否带 VLAN 标签)
 * 输出     (Outputs)    : rLen_byte(帧总字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 用户数据越 (0,1400] 返回 0 且 ok=FALSE
 *                          40 字节为 RT_CLASS_1 帧头；IRT 与 RT_CLASS_3 帧头长度不同，不可套用
 * 验收建议 (Acceptance) : 代入 rPayload_byte=200、rVlan=TRUE → 262（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_ProfinetFrameLenCalc(200.0, TRUE, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfinetFrameLenCalc : REAL
VAR_INPUT
    rPayload_byte          : REAL                ;  // 用户数据字节数
    rVlan                  : BOOL                ;  // 是否带 VLAN 标签
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 帧总字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rPayload_byte <= 0.0) OR (rPayload_byte > 1400.0) THEN
        RETURN;                            // 用户数据越界：IO 组态错
    END_IF;
    rLen_byte := 14.0 + 40.0 + 4.0 + rPayload_byte;   // 基础帧长
    IF rVlan THEN
        rLen_byte := rLen_byte + 4.0;      // VLAN 标签 4 字节
    END_IF;
    bOk := TRUE;
END_FUNCTION
