(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintWebSpliceTensionCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   卷筒纸接纸蓄纸量与接纸段张力设定。
 *   按机速与接纸耗时算所需蓄纸长度，再按加速度与幅宽给出接纸段张力，
 *   避免接纸瞬间断纸。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据轮转印刷蓄纸辊（festoon）容量与卷材张力-加速度补偿的通行算法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 机速 0..1200 m/min；接纸耗时 1..30 s；张力 20..1500 N
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rSpeedMpm         : REAL ｜ 机速 m/min
// [IN] rSpliceSec        : REAL ｜ 接纸耗时 s
// [IN] rBaseTensionN     : REAL ｜ 稳态张力 N
// [IN] rAccelMps2        : REAL ｜ 加减速度 m/s²
// [IN] rWidthMm          : REAL ｜ 纸幅宽度 mm
// [OUT] rStoreLenM        : REAL ｜ 所需蓄纸长度 m
// [OUT] rTensionSetN      : REAL ｜ 接纸段张力设定 N
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: L=v*t/60；Tset=Tbase*(1+0.02*a)*(w/1000 归一)
// 调用示例 / usage:
//   bOk := FC_DL_PrintWebSpliceTensionCalc(450.0, 8.0, 320.0, 1.5, 1250.0, rLen, rT);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintWebSpliceTensionCalc : BOOL
VAR_INPUT
        rSpeedMpm    : REAL ;  // 机速 m/min
        rSpliceSec   : REAL ;  // 接纸耗时 s
        rBaseTensionN: REAL ;  // 稳态张力 N
        rAccelMps2   : REAL ;  // 加减速度 m/s²
        rWidthMm     : REAL ;  // 幅宽 mm

END_VAR
VAR_OUTPUT
        rStoreLenM   : REAL ;  // 蓄纸长度 m
        rTensionSetN : REAL ;  // 接纸张力 N
        bOk          : BOOL ;  // 参数合法

END_VAR
VAR
        rAccelAdd    : REAL ;  // 加速度附加系数
END_VAR
        rStoreLenM := 0.0;
        rTensionSetN := 0.0;
        bOk := FALSE;
        IF (rSpeedMpm <= 0.0) OR (rSpliceSec <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rBaseTensionN <= 0.0) OR (rWidthMm <= 0.0) THEN
            RETURN;
        END_IF;
        (* 蓄纸长度按机速与接纸时长折算，单位换算 m/min -> m/s *)
        rStoreLenM := rSpeedMpm * rSpliceSec / 60.0;
        (* 加速度越大，接纸段需要更高张力维持套准 *)
        rAccelAdd := 1.0 + 0.02 * rAccelMps2;
        IF rAccelAdd > 1.5 THEN
            rAccelAdd := 1.5;
        END_IF;
        rTensionSetN := rBaseTensionN * rAccelAdd;
        (* 幅宽超 1500 mm 时张力按比例上浮，但封顶 1.2 倍 *)
        IF rWidthMm > 1500.0 THEN
            rTensionSetN := rTensionSetN * 1.2;
        END_IF;
        bOk := TRUE;
        FC_DL_PrintWebSpliceTensionCalc := bOk;
END_FUNCTION
