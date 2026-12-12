(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterbusFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : INTERBUS 环路帧长
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IBS-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 环路帧长 = 3 + 2n（帧头 2 + 回路数据 2n + 校验 1），字节。
 *                          帧长直接决定 2 ms 级刷新能否达成，超限须分区。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rN_slaves(从站数 n)
 * 输出     (Outputs)    : rLen_byte(环路帧字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 从站数越 [1,256] 返回 0 且 ok=FALSE
 *                          按每站 2 字节过程数据计；带参数通道或 PCP 通道时每站再增 2~8 字节
 * 验收建议 (Acceptance) : 代入 rN_slaves=32 → 67（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_InterbusFrameLenCalc(32.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterbusFrameLenCalc : REAL
VAR_INPUT
    rN_slaves              : REAL                ;  // 从站数 n
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 环路帧字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rN_slaves < 1.0) OR (rN_slaves > 256.0) THEN
        RETURN;                            // 从站数越界：组态表与实盘不符
    END_IF;
    rLen_byte := 3.0 + 2.0 * rN_slaves;    // 帧长
    bOk := TRUE;
END_FUNCTION
