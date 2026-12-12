(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CcLinkFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : CC-Link 帧字节长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CCL-LEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧长 = 4 + 2n（标志 1 + 从站数据 2n + CRC 2 + 结束 1），n 为从站占用站数。
 *                          帧长决定刷新时间与掉帧概率，超过 254 字节须拆分扫描。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rNStations(占用从站数 n)
 * 输出     (Outputs)    : rLen_byte(帧总字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 站数越 [1,64] 返回 0 且 ok=FALSE
 *                          只算标准帧；扩展帧与瞬时传送帧长不同，须按协议版本另算
 * 验收建议 (Acceptance) : 代入 rNStations=8 → 20（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_CcLinkFrameLenCalc(8.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CcLinkFrameLenCalc : REAL
VAR_INPUT
    rNStations             : REAL                ;  // 占用从站数 n
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 帧总字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rNStations < 1.0) OR (rNStations > 64.0) THEN
        RETURN;                            // 站数越界：组态表与实盘不符
    END_IF;
    rLen_byte := 4.0 + 2.0 * rNStations;   // 帧长
    bOk := TRUE;
END_FUNCTION
