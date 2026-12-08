(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineDeckHatchCoverSeq
 * 类型 (Type)           : FB（功能块，状态内藏）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·舱盖联锁
 * 功能 (Function)       :
 *   货舱舱盖开闭联锁与状态机：只有"已解锁 + 无货 + 液压就绪 + 船速允许"才放行开盖。
 *   为什么必须四条件与：航行中开盖是散货船灭船事故的第一诱因；
 *   SOLAS 要求舱盖在开盖前确认压紧器全松，压紧器未松而强行顶升会撕裂舱盖板。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 只出许可与状态，不驱动液压阀；iState 供 HMI 显示
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bOpenCmd       : BOOL                     ｜ 开盖指令
// [IN  ] bCloseCmd      : BOOL                     ｜ 关盖指令
// [IN  ] bClampsReleased : BOOL                     ｜ 压紧器全松
// [IN  ] bHoldEmpty     : BOOL                     ｜ 舱内无货
// [IN  ] bHydReady      : BOOL                     ｜ 液压就绪
// [IN  ] bSpeedOk       : BOOL                     ｜ 船速允许
// [IN  ] bFullyOpen     : BOOL                     ｜ 全开限位
// [IN  ] bFullyClosed   : BOOL                     ｜ 全关限位
// [OUT ] iState         : INT                      ｜ 状态码 0..3
// [OUT ] bAllowOpen     : BOOL                     ｜ 放行开盖
// [OUT ] bBlockOpen     : BOOL                     ｜ 拒绝开盖
// [OUT ] bAllowClose    : BOOL                     ｜ 放行关盖
// [LOC ] bPermit        : BOOL                     ｜ 开盖四条件
// 计算口径 / formula:
//   状态机 0 待机 / 1 开盖中 / 2 全开 / 3 关盖中；四条件与才置 1
// 调用示例 / usage:
//   r := FB_DL_MarineDeckHatchCoverSeq(bOpenCmd := TRUE, bCloseCmd := FALSE, bClampsReleased := TRUE,
//                bHoldEmpty := TRUE, bHydReady := TRUE, bSpeedOk := TRUE,
//                bFullyOpen := FALSE, bFullyClosed := TRUE, iState => 1,
//                bAllowOpen => TRUE, bBlockOpen => FALSE, bAllowClose => FALSE);
//   // 四条件全满足 + 开盖指令 → 状态 1、放行开盖 → iState=1；bAllowOpen=TRUE；bBlockOpen=FALSE；bAllowClose=FALSE
// 扫描周期 / scan:  每 200 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineDeckHatchCoverSeq
VAR_INPUT
    bOpenCmd       : BOOL                      ;  // 开盖指令 / open command
    bCloseCmd      : BOOL                      ;  // 关盖指令 / close command
    bClampsReleased: BOOL                      ;  // 压紧器全松 / clamps released
    bHoldEmpty     : BOOL                      ;  // 舱内无货 / hold empty
    bHydReady      : BOOL                      ;  // 液压就绪 / hydraulic ready
    bSpeedOk       : BOOL                      ;  // 船速允许 / speed ok
    bFullyOpen     : BOOL                      ;  // 全开限位 / fully open limit
    bFullyClosed   : BOOL                      ;  // 全关限位 / fully closed limit
END_VAR
VAR_OUTPUT
    iState         : INT                       ;  // 状态码 0..3 / state
    bAllowOpen     : BOOL                      ;  // 放行开盖 / allow open
    bBlockOpen     : BOOL                      ;  // 拒绝开盖 / block open
    bAllowClose    : BOOL                      ;  // 放行关盖 / allow close
END_VAR
VAR
    bPermit        : BOOL                      ;  // 开盖四条件 / open permit
END_VAR
VAR CONSTANT
    ST_IDLE                   : INT      := 0                ;  // 待机 / idle
    ST_OPENING                : INT      := 1                ;  // 开盖中 / opening
    ST_OPEN                   : INT      := 2                ;  // 全开 / open
    ST_CLOSING                : INT      := 3                ;  // 关盖中 / closing
END_VAR
bPermit := bClampsReleased AND bHoldEmpty AND bHydReady AND bSpeedOk;

bAllowOpen := FALSE;
bBlockOpen := FALSE;
bAllowClose := FALSE;

CASE iState OF
0:  // 待机
    IF bOpenCmd THEN
        IF bPermit THEN
            bAllowOpen := TRUE;
            iState := 1;
        ELSE
            bBlockOpen := TRUE;
        END_IF;
    END_IF;
1:  // 开盖中
    bAllowOpen := bPermit;
    IF bFullyOpen THEN iState := 2; END_IF;
    IF bCloseCmd THEN iState := 3; END_IF;
2:  // 全开
    IF bCloseCmd THEN
        bAllowClose := TRUE;
        iState := 3;
    END_IF;
3:  // 关盖中
    bAllowClose := TRUE;
    IF bFullyClosed THEN iState := 0; END_IF;
ELSE
    iState := 0;
END_CASE;
END_FUNCTION_BLOCK
