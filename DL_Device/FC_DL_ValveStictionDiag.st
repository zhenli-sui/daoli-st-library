(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStictionDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   用「命令-阀位」滞环的椭圆近似面积与激励幅值求粘滞指数，替代只看单点偏差的粗判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；激励幅值须大于 3 倍粘滞带才有效（否则散点退化为直线，指数失真）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAmpPct        : REAL                     ｜ 激励幅值（峰峰值 %）
// [IN  ] rGapPct        : REAL                     ｜ 最大滞环间隙（%）
// [IN  ] nSamples       : INT                      ｜ 辨识样本数
// [OUT ] rLoopAreaPct2  : REAL                     ｜ 椭圆环面积（%²）
// [OUT ] rStictionIndex : REAL                     ｜ 粘滞指数（无量纲）
// [OUT ] bStiction      : BOOL                     ｜ 判为粘滞
// [OUT ] bValid         : BOOL                     ｜ 样本与幅值是否够用
// [LOC ] rArea          : REAL                     ｜ 面积
// [LOC ] rSi            : REAL                     ｜ 指数
// 计算口径 / formula:
//   S=π*A*g/4；SI=S/(0.5*A²)=π*g/(2A)；SI>0.15 判粘滞
// 调用示例 / usage:
//   r := FC_DL_ValveStictionDiag(rAmpPct := 10.0, rGapPct := 1.0, nSamples := 120,
//                rLoopAreaPct2 => 7.854, rStictionIndex => 0.1571, bStiction => TRUE,
//                bValid => TRUE);
//   // 间隙 1% / 幅值 10% → 指数 0.157，略超 0.15 判粘滞 → rLoopAreaPct2=7.854；rStictionIndex=0.1571；bStiction=TRUE；bValid=TRUE
// 扫描周期 / scan:  仅在阶跃/正弦激励期间调用；稳态运行时不可辨识，应先做激励实验
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveStictionDiag : BOOL
VAR_INPUT
    rAmpPct        : REAL                      ;  // 激励幅值（峰峰值 %） / 
    rGapPct        : REAL                      ;  // 最大滞环间隙（%） / 
    nSamples       : INT                       ;  // 辨识样本数 / 
END_VAR
VAR_OUTPUT
    rLoopAreaPct2  : REAL                      ;  // 椭圆环面积（%²） / 
    rStictionIndex : REAL                      ;  // 粘滞指数（无量纲） / 
    bStiction      : BOOL                      ;  // 判为粘滞 / 
    bValid         : BOOL                      ;  // 样本与幅值是否够用 / 
END_VAR
VAR
    rArea          : REAL                      ;  // 面积 / 
    rSi            : REAL                      ;  // 指数 / 
END_VAR
VAR CONSTANT
    PI                        : REAL     := 3.1415927        ;  // 圆周率 / pi
    SI_LIM                    : REAL     := 0.15             ;  // 粘滞判据 / stiction limit
    NS_MIN                    : INT      := 40               ;  // 最小样本数 / min samples
END_VAR
IF (nSamples < NS_MIN) OR (rAmpPct <= 0.01) THEN
    bValid := FALSE;
    rLoopAreaPct2 := 0.0;
    rStictionIndex := 0.0;
    bStiction := FALSE;
    RETURN;
END_IF;
bValid := TRUE;
rArea := PI * rAmpPct * rGapPct / 4.0;
IF rArea < 0.0 THEN
    rArea := 0.0;
END_IF;
rLoopAreaPct2 := rArea;
rSi := PI * rGapPct / (2.0 * rAmpPct);
rStictionIndex := rSi;
bStiction := rSi > SI_LIM;
END_FUNCTION
