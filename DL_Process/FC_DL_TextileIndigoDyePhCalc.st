(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileIndigoDyePhCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   靛蓝染液 pH 与保险粉补加量。
 *   按 pH 偏差与浴量算烧碱补加量，按浓度与液量算保险粉补加量，
 *   两者都带单次上限，防止过还原。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据靛蓝隐色体还原染色的 pH 11~12.5 控制窗口与保险粉当量经验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : pH 8..14；浴量 10..50000 L；补加不超过浴量 2 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rPhMeas           : REAL ｜ 实测 pH
// [IN] rPhTarget         : REAL ｜ 目标 pH
// [IN] rBathL            : REAL ｜ 染液体积 L
// [IN] rNaohGperLPerPh   : REAL ｜ 每升每 pH 需碱 g
// [IN] rHydrosulfiteGL   : REAL ｜ 目标保险粉浓度 g/L
// [OUT] rNaohG            : REAL ｜ 需补烧碱 g
// [OUT] rHydrosulfiteG    : REAL ｜ 需补保险粉 g
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: NaOH=V*dpH*c；Na2S2O4=V*conc；均封顶浴量 2 %
// 调用示例 / usage:
//   bOk := FC_DL_TextileIndigoDyePhCalc(11.2, 12.0, 3000.0, 0.35, 2.5, rNaoh, rHyd);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileIndigoDyePhCalc : BOOL
VAR_INPUT
        rPhMeas        : REAL ;  // 实测 pH
        rPhTarget      : REAL ;  // 目标 pH
        rBathL         : REAL ;  // 染液体积 L
        rNaohGperLPerPh: REAL ;  // 每升每 pH 碱量 g
        rHydrosulfiteGL: REAL ;  // 保险粉目标浓度 g/L

END_VAR
VAR_OUTPUT
        rNaohG          : REAL ;  // 补碱量 g
        rHydrosulfiteG  : REAL ;  // 补保险粉 g
        bOk             : BOOL ;  // 参数合法

END_VAR
VAR
        rDph  : REAL ;  // pH 偏差
        rCapG : REAL ;  // 单次上限 g
END_VAR
        rNaohG := 0.0;
        rHydrosulfiteG := 0.0;
        bOk := FALSE;
        IF (rBathL <= 0.0) OR (rPhMeas < 0.0) OR (rPhTarget < 0.0) THEN
            RETURN;
        END_IF;
        IF rNaohGperLPerPh <= 0.0 THEN
            RETURN;
        END_IF;
        rCapG := rBathL * 0.02;
        rDph := rPhTarget - rPhMeas;
        (* pH 已高于目标时不再补碱，避免强碱损伤纤维 *)
        IF rDph > 0.05 THEN
            rNaohG := rBathL * rDph * rNaohGperLPerPh;
            IF rNaohG > rCapG THEN
                rNaohG := rCapG;
            END_IF;
        END_IF;
        (* 保险粉按目标浓度与液量折算，上限同为 2 % 浴量 *)
        IF rHydrosulfiteGL > 0.0 THEN
            rHydrosulfiteG := rBathL * rHydrosulfiteGL / 100.0;
            IF rHydrosulfiteG > rCapG THEN
                rHydrosulfiteG := rCapG;
            END_IF;
        END_IF;
        bOk := TRUE;
        FC_DL_TextileIndigoDyePhCalc := bOk;
END_FUNCTION
