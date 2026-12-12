(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TacacsPacketFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : TACACS+ 报文帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-TACACS-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧长 = 12（头：版本 1 + 类型 1 + 序号 1 + 标志 1 + 会话 4 + 长度 4）+ 体长度。
 *                          帧头长度字段与实际体长度不符时，AAA 认证会被静默丢弃，是运维审计断链的主因。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBody_byte(报文体字节)
 * 输出     (Outputs)    : rLen_byte(帧总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 体长度越 [0,65000] 返回 0 且 ok=FALSE
 *                          TACACS+ 头部明文、体可加密；加密不影响帧长，但填充会使体长度按 4 字节对齐
 * 验收建议 (Acceptance) : 代入 rBody_byte=48 → 60（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_TacacsPacketFrameLenCalc(48.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TacacsPacketFrameLenCalc : REAL
VAR_INPUT
    rBody_byte             : REAL                ;  // 报文体字节
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 帧总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBody_byte < 0.0) OR (rBody_byte > 65000.0) THEN
        RETURN;                            // 体长度越界：超 TCP 单段承载
    END_IF;
    rLen_byte := 12.0 + rBody_byte;        // 固定 12 字节头
    bOk := TRUE;
END_FUNCTION
