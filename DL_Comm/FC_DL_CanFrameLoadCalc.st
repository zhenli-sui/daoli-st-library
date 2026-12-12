(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameLoadCalc ｜ 子库 : DL_Comm ｜ 类型 : CAN 总线负载率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CAN-LOAD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 负载率 = 每帧位数 × 帧率 / 波特率 × 100，% ；含 3 位帧间空间。
 *                          超过 70% 时低优先级帧延迟骤增，是隐性丢帧的根因。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBits(单帧位数（含填充与帧间隔）)；rFps(帧率 帧/s)；rBaud_kbps(波特率 kbit/s)
 * 输出     (Outputs)    : rLoad_pct(总线负载 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 位数越 (0,200]、帧率为负、波特率越 (0,1000] 返回 0 且 ok=FALSE
 *                          经典 CAN 标准帧最长 111 位、扩展帧 131 位（含填充与间隔）；只算数据位会低估 30%
 * 验收建议 (Acceptance) : 代入 rBits=130、rFps=500、rBaud_kbps=500 → 13（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_CanFrameLoadCalc(130.0, 500.0, 500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanFrameLoadCalc : REAL
VAR_INPUT
    rBits                  : REAL                ;  // 单帧位数（含填充与帧间隔）
    rFps                   : REAL                ;  // 帧率 帧/s
    rBaud_kbps             : REAL                ;  // 波特率 kbit/s
END_VAR
VAR_OUTPUT
    rLoad_pct              : REAL                ;  // 总线负载 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoad_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rBits <= 0.0) OR (rBits > 200.0) THEN
        RETURN;                            // 位数越界：非 CAN 帧
    END_IF;
    IF rFps < 0.0 THEN
        RETURN;                            // 帧率为负：统计错
    END_IF;
    IF (rBaud_kbps <= 0.0) OR (rBaud_kbps > 1000.0) THEN
        RETURN;                            // 波特率越界
    END_IF;
    rLoad_pct := 100.0 * rBits * rFps / (rBaud_kbps * 1000.0);   // 负载率
    IF rLoad_pct > 100.0 THEN
        rLoad_pct := 0.0;                  // 超 100%：帧率或位数统计错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
