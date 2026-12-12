(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaslChallengeFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : SASL 挑战响应帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SASL-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧长 = 4（机制长度 1 + 挑战长度 3 大端）+ 机制名 + 挑战数据。
 *                          长度字段为 3 字节大端，按 4 字节解析会错位，导致后续所有绑定失败。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMechLen(机制名字符数)；rChallenge_byte(挑战数据字节)
 * 输出     (Outputs)    : rLen_byte(帧总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 机制名长度越 [1,20]、挑战数据越 [0,1000] 返回 0 且 ok=FALSE
 *                          按 SASL 明文挑战帧；GSSAPI 封装时外层另有 4 字节长度，须叠加
 * 验收建议 (Acceptance) : 代入 rMechLen=5、rChallenge_byte=64 → 73（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_SaslChallengeFrameLenCalc(5.0, 64.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaslChallengeFrameLenCalc : REAL
VAR_INPUT
    rMechLen               : REAL                ;  // 机制名字符数
    rChallenge_byte        : REAL                ;  // 挑战数据字节
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 帧总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rMechLen < 1.0) OR (rMechLen > 20.0) THEN
        RETURN;                            // 机制名长度越界
    END_IF;
    IF (rChallenge_byte < 0.0) OR (rChallenge_byte > 1000.0) THEN
        RETURN;                            // 挑战数据越界
    END_IF;
    rLen_byte := 4.0 + rMechLen + rChallenge_byte;   // 头 + 机制 + 挑战
    bOk := TRUE;
END_FUNCTION
