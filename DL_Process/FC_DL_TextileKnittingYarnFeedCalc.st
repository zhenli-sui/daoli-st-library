(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileKnittingYarnFeedCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   圆机输纱器送纱长度与张力设定。
 *   按线圈长度与针数算每转送纱量，再乘转速得纱线线速度；
 *   按输入张力与伸长率给出输纱张力设定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据纬编织物线圈长度（course length）与送纱张力-伸长关系的通行算法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 线圈长度 1..30 mm；针数 48..3600；转速 5..60 r/min
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCourseMm         : REAL ｜ 每横列线圈长度 mm
// [IN] nNeedles          : INT ｜ 总针数
// [IN] rSpeedRpm         : REAL ｜ 转速 r/min
// [IN] rTensionCn        : REAL ｜ 输入纱张力 cN
// [IN] rElongPct         : REAL ｜ 纱线伸长率 %
// [OUT] rFeedMm           : REAL ｜ 每转送纱 mm
// [OUT] rYarnMpm          : REAL ｜ 纱线线速度 m/min
// [OUT] rTensionSetCn     : REAL ｜ 张力设定 cN
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Feed=course*n；v=Feed*rpm/1000；Tset=T*(1+elong/100)
// 调用示例 / usage:
//   bOk := FC_DL_TextileKnittingYarnFeedCalc(3.2, 1584, 22.0, 8.0, 6.0, rF, rV, rT);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileKnittingYarnFeedCalc : BOOL
VAR_INPUT
        rCourseMm  : REAL ;  // 线圈长度 mm
        nNeedles   : INT  ;  // 总针数
        rSpeedRpm  : REAL ;  // 转速 r/min
        rTensionCn : REAL ;  // 输入张力 cN
        rElongPct  : REAL ;  // 伸长率 %

END_VAR
VAR_OUTPUT
        rFeedMm       : REAL ;  // 每转送纱 mm
        rYarnMpm      : REAL ;  // 纱线线速度 m/min
        rTensionSetCn : REAL ;  // 张力设定 cN
        bOk           : BOOL ;  // 参数合法

END_VAR
VAR
        rElongAdd : REAL ;  // 伸长附加系数
END_VAR
        rFeedMm := 0.0;
        rYarnMpm := 0.0;
        rTensionSetCn := 0.0;
        bOk := FALSE;
        IF (rCourseMm <= 0.0) OR (nNeedles <= 0) THEN
            RETURN;
        END_IF;
        IF (rSpeedRpm < 0.0) OR (rTensionCn < 0.0) THEN
            RETURN;
        END_IF;
        (* 每转送纱量 = 线圈长度 * 针数 *)
        rFeedMm := rCourseMm * INT_TO_REAL(nNeedles);
        rYarnMpm := rFeedMm * rSpeedRpm / 1000.0;
        (* 伸长率越大，需补偿的张力越高；封顶 50 % 防止过补偿 *)
        rElongAdd := 1.0 + rElongPct / 100.0;
        IF rElongAdd > 1.5 THEN
            rElongAdd := 1.5;
        END_IF;
        rTensionSetCn := rTensionCn * rElongAdd;
        bOk := TRUE;
        FC_DL_TextileKnittingYarnFeedCalc := bOk;
END_FUNCTION
