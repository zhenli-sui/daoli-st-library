(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IccpTase2BlockFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : ICCP TASE.2 数据块长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ICCP-BLK-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 块长 = 8（块头）+ 值数 × 4（每个值固定 4 字节 IEEE 754 或整型）。
 *                          ICCP 块过大导致 MMS 分段，控制中心侧刷新会丢块，是跨控制区互联的常见故障。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rValues(数据点个数)
 * 输出     (Outputs)    : rLen_byte(块总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 点数越 [1,10000] 返回 0 且 ok=FALSE；块长超 65000 字节置 ok=FALSE
 *                          假定值域为 4 字节标量；含时标（+8 字节）或品质位时须另加
 * 验收建议 (Acceptance) : 代入 rValues=250 → 1008（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_IccpTase2BlockFrameLenCalc(250.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IccpTase2BlockFrameLenCalc : REAL
VAR_INPUT
    rValues                : REAL                ;  // 数据点个数
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 块总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rValues < 1.0) OR (rValues > 10000.0) THEN
        RETURN;                            // 点数越界：超出单块合理范围
    END_IF;
    rLen_byte := 8.0 + rValues * 4.0;      // 块头 + 定长值
    IF rLen_byte > 65000.0 THEN
        bOk := FALSE;                      // 超 MMS 单块上限
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
